"""주문·후기·판매자 응답 모양 (API 명세 1-4 "주문"·"후기", #18)과 주문·후기 쓰기 검사 (#11, #16)

자재·회원 응답은 v1 serializers.py에 있고, 새 API의 응답·검사는 이 파일에 둔다.
"""
from django.core.files.storage import default_storage
from django.db import IntegrityError, transaction
from django.db.models import Avg
from django.utils import timezone
from rest_framework import serializers
from rest_framework.exceptions import NotFound, ValidationError

from .models import CompanyMember, Material, Order, Payment, Review
from .pricing import get_current_price, on_sale
from .serializers import get_timesale_or_none


def photo_url(material, request):
    """사진 주소. 사진이 없으면 None (v1 MaterialSerializer.get_photo_url과 같은 규칙)"""
    if not material.photo:
        return None
    url = default_storage.url(material.photo)
    return request.build_absolute_uri(url) if request else url


def seller_json(company):
    return {'company_id': company.company_id, 'company_name': company.company_name}


def make_qr_code(order):
    """수거증 번호이자 QR 내용: EX-수거날짜(YYMMDD)-주문번호 4자리 (예: EX-260930-0142)"""
    day = timezone.localtime(order.pickup.pickup_time).strftime('%y%m%d')
    return f'EX-{day}-{order.order_id:04d}'


def has_review(order):
    return Review.objects.filter(order=order).exists()


class OrderSerializer(serializers.ModelSerializer):
    """주문 응답 (#11~#15)"""

    material = serializers.SerializerMethodField()
    seller = serializers.SerializerMethodField()
    pickup = serializers.SerializerMethodField()
    payment = serializers.SerializerMethodField()
    has_review = serializers.SerializerMethodField()

    class Meta:
        model = Order
        fields = [
            'order_id', 'qr_code', 'order_status', 'ordered_at', 'quantity',
            'order_price', 'material', 'seller', 'pickup', 'payment', 'has_review',
        ]

    def get_material(self, order):
        material = order.material
        return {
            'material_id': material.material_id,
            'name': material.name,
            'category': material.category,
            'sale_type': material.sale_type,
            'photo_url': photo_url(material, self.context.get('request')),
            'pickup_location': material.pickup_location,
        }

    def get_seller(self, order):
        return seller_json(order.material.seller_company)

    def get_pickup(self, order):
        pickup_time = serializers.DateTimeField().to_representation(order.pickup.pickup_time)
        return {'pickup_id': order.pickup.pickup_id, 'pickup_time': pickup_time}

    def get_payment(self, order):
        payment = order.payment
        return {
            'payment_id': payment.payment_id,
            'payment_amount': payment.payment_amount,
            'payment_method': payment.payment_method,
        }

    def get_has_review(self, order):
        return has_review(order)


def hide_name(name):
    """개인 이름 가운데를 가린다: 김민지 → 김*지, 김에코 → 김*코, 이솔 → 이*"""
    if len(name) <= 1:
        return name
    if len(name) == 2:
        return name[0] + '*'
    return name[0] + '*' * (len(name) - 2) + name[-1]


class ReviewSerializer(serializers.ModelSerializer):
    """후기 응답 (#16, #19)"""

    order_id = serializers.IntegerField(source='order.order_id', read_only=True)
    material_name = serializers.CharField(source='order.material.name', read_only=True)
    seller = serializers.SerializerMethodField()
    buyer_name = serializers.SerializerMethodField()

    class Meta:
        model = Review
        fields = [
            'review_id', 'order_id', 'rating', 'content', 'created_at',
            'material_name', 'seller', 'buyer_name',
        ]

    def get_seller(self, review):
        return seller_json(review.order.material.seller_company)

    def get_buyer_name(self, review):
        # 개인은 이름 가운데를 가리고, 기업은 상호명 그대로 (API 명세 8장 15)
        order = review.order
        if order.buyer_individual:
            return hide_name(order.buyer_individual.name)
        return order.buyer_company.company_name


def seller_profile(company):
    """판매자 프로필 응답 (#18)"""
    reviews = Review.objects.filter(order__material__seller_company=company)
    average = reviews.aggregate(average=Avg('rating'))['average']
    return {
        'company_id': company.company_id,
        'company_name': company.company_name,
        'industry': company.industry,
        # 누적 판매 = 수거 완료된 주문 수 (API 명세 8장 13)
        'sales_count': Order.objects.filter(
            material__seller_company=company, order_status='COMPLETED'
        ).count(),
        # 후기가 없으면 None → 앱은 "평가 없음"
        'rating_average': None if average is None else round(average, 1),
        'review_count': reviews.count(),
        'selling_count': on_sale(company.materials.all()).count(),
    }


def bad_request(message):
    """400 {"detail": "문구"} (칸이 아닌 오류)"""
    return ValidationError({'detail': message})


def field_error(field, message):
    """400 {"칸": ["문구"]}"""
    return ValidationError({field: [message]})


def buyer_fields(member):
    """로그인한 회원 → 주문의 구매자 칸 (기업이면 buyer_company, 개인이면 buyer_individual)"""
    if isinstance(member, CompanyMember):
        return {'buyer_company': member}
    return {'buyer_individual': member}


class OrderCreateSerializer(serializers.Serializer):
    """주문·결제 요청 (#11). 금액은 받지 않고 서버가 계산한다."""

    material_id = serializers.IntegerField()
    pickup_id = serializers.IntegerField()
    quantity = serializers.IntegerField(
        min_value=1, error_messages={'min_value': '1개 이상이어야 합니다.'}
    )
    payment_method = serializers.ChoiceField(choices=['CARD', 'BANK_TRANSFER'])

    def create(self, data):
        buyer = self.context['request'].user
        now = timezone.now()
        # 주문 저장, QR 번호, 결제 저장, 수량 줄이기를 한 번에 (하나라도 실패하면 모두 취소)
        with transaction.atomic():
            # 자재를 잠근다: 같은 자재를 동시에 주문해도 수량을 차례로 줄인다
            material = Material.objects.select_for_update().filter(
                pk=data['material_id']
            ).first()
            if material is None:
                raise NotFound('자재를 찾을 수 없습니다.')
            unit_price = self.check(material, buyer, data, now)

            try:
                with transaction.atomic():
                    order = Order.objects.create(
                        material=material, pickup_id=data['pickup_id'],
                        quantity=data['quantity'], order_price=unit_price * data['quantity'],
                        **buyer_fields(buyer),
                    )
            except IntegrityError:
                # 검사와 저장 사이에 다른 사람이 같은 슬롯을 먼저 주문한 경우 (DB pickup 유일)
                raise field_error('pickup_id', '이미 예약된 수거 시간입니다.')

            order.qr_code = make_qr_code(order)  # 번호(order_id)가 생긴 뒤 만든다
            order.save(update_fields=['qr_code'])
            Payment.objects.create(
                order=order, payment_amount=order.order_price,  # 수수료 없음
                payment_method=data['payment_method'],
            )
            material.quantity -= data['quantity']
            material.save(update_fields=['quantity'])
        return order

    def check(self, material, buyer, data, now):
        """주문할 수 있는지 확인하고 1개 가격을 돌려준다. (앱 DummyOrderStore.create와 같은 순서)"""
        timesale = get_timesale_or_none(material)
        if material.quantity <= 0:
            raise bad_request('판매가 끝난 자재입니다.')
        if timesale and timesale.deadline <= now:
            raise bad_request('마감된 타임세일입니다.')
        if isinstance(buyer, CompanyMember) and buyer.pk == material.seller_company_id:
            raise bad_request('내가 등록한 자재는 주문할 수 없습니다.')

        slot = material.pickup_slots.filter(pk=data['pickup_id']).first()
        if slot is None:
            raise field_error('pickup_id', '이 자재의 수거 시간이 아닙니다.')
        if slot.pickup_time <= now:
            raise field_error('pickup_id', '지난 수거 시간입니다.')
        if Order.objects.filter(pickup=slot).exists():
            raise field_error('pickup_id', '이미 예약된 수거 시간입니다.')
        if data['quantity'] > material.quantity:
            raise field_error('quantity', '남은 수량보다 많이 주문할 수 없습니다.')

        # 1개 가격: 정가는 price, 타임세일은 지금 가격 (주문 순간 확정)
        return get_current_price(timesale, now) if timesale else material.price


class ReviewCreateSerializer(serializers.Serializer):
    """후기 쓰기 요청 (#16)"""

    rating = serializers.IntegerField(
        min_value=1, max_value=5,
        error_messages={
            'min_value': '1에서 5 사이로 입력해 주세요.',
            'max_value': '1에서 5 사이로 입력해 주세요.',
        },
    )
    content = serializers.CharField(
        max_length=500, required=False, allow_blank=True, allow_null=True,
        error_messages={'max_length': '500자 이하로 입력해 주세요.'},
    )

    def create(self, data):
        try:
            with transaction.atomic():
                return Review.objects.create(order=self.context['order'], **data)
        except IntegrityError:
            # 동시에 두 번 보낸 경우 (DB order 유일)
            raise bad_request('이미 후기를 쓴 주문입니다.')
