"""주문·후기·판매자 응답 모양 (API 명세 1-4 "주문"·"후기", #18)

자재·회원 응답은 v1 serializers.py에 있고, 새 API의 응답은 이 파일에 둔다.
"""
from django.core.files.storage import default_storage
from django.db.models import Avg
from django.utils import timezone
from rest_framework import serializers

from .models import Order, Review
from .pricing import on_sale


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
