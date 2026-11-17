import os
import uuid
from decimal import Decimal

from django.contrib.auth.hashers import make_password
from django.core.exceptions import ObjectDoesNotExist
from django.core.files.storage import default_storage
from django.db import IntegrityError, transaction
from django.utils import timezone
from rest_framework import serializers

from .models import CompanyMember, IndividualMember, Material, PickupSlot, TimeSale
from .pricing import get_current_price
from .vision import judge_grade


class CompanySignupSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True, min_length=8)

    class Meta:
        model = CompanyMember
        fields = [
            'company_id', 'company_name', 'business_number',
            'manager_name', 'industry', 'email', 'password',
        ]
        read_only_fields = ['company_id']

    def validate_business_number(self, value):
        if not (value.isdigit() and len(value) == 10):
            raise serializers.ValidationError('사업자등록번호는 - 없이 숫자 10자리로 입력해 주세요.')
        return value

    def create(self, validated_data):
        password = validated_data.pop('password')
        return CompanyMember.objects.create(
            password_hash=make_password(password), **validated_data
        )


class IndividualSignupSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True, min_length=8)

    class Meta:
        model = IndividualMember
        fields = [
            'individual_id', 'name', 'interest_region',
            'interest_category', 'email', 'password',
        ]
        read_only_fields = ['individual_id']

    def create(self, validated_data):
        password = validated_data.pop('password')
        return IndividualMember.objects.create(
            password_hash=make_password(password), **validated_data
        )


class LoginSerializer(serializers.Serializer):
    member_type = serializers.ChoiceField(choices=['company', 'individual'])
    email = serializers.EmailField()
    password = serializers.CharField(write_only=True)


def get_timesale_or_none(material):
    """타임세일 정보가 없으면 오류 대신 None을 돌려준다."""
    try:
        return material.timesale
    except ObjectDoesNotExist:
        return None


class TimeSaleSerializer(serializers.ModelSerializer):
    is_ended = serializers.SerializerMethodField()

    class Meta:
        model = TimeSale
        fields = [
            'start_price', 'min_price', 'drop_per_hour',
            'start_at', 'deadline', 'is_ended',
        ]

    def get_is_ended(self, obj):
        return timezone.now() >= obj.deadline


class MaterialSerializer(serializers.ModelSerializer):
    """자재 목록·상세 조회 응답용"""

    current_price = serializers.SerializerMethodField()
    photo_url = serializers.SerializerMethodField()
    seller = serializers.SerializerMethodField()
    timesale = serializers.SerializerMethodField()

    class Meta:
        model = Material
        fields = [
            'material_id', 'name', 'category', 'condition_grade', 'sale_type',
            'quantity', 'weight_kg', 'origin_price', 'price', 'current_price',
            'photo_url', 'pickup_location', 'seller', 'timesale',
        ]

    def get_current_price(self, obj):
        if obj.sale_type == 'TIMESALE':
            timesale = get_timesale_or_none(obj)
            return get_current_price(timesale) if timesale else None
        return obj.price

    def get_photo_url(self, obj):
        if not obj.photo:
            return None
        url = default_storage.url(obj.photo)
        request = self.context.get('request')
        return request.build_absolute_uri(url) if request else url

    def get_seller(self, obj):
        return {
            'company_id': obj.seller_company.company_id,
            'company_name': obj.seller_company.company_name,
        }

    def get_timesale(self, obj):
        timesale = get_timesale_or_none(obj)
        return TimeSaleSerializer(timesale).data if timesale else None


def get_upcoming_slots(material):
    """지난 시간을 뺀 수거 슬롯을 시간순으로 가져온다. (주문 정보도 같이)"""
    return (
        material.pickup_slots
        .filter(pickup_time__gt=timezone.now())
        .select_related('order')
        .order_by('pickup_time')
    )


class PickupSlotSerializer(serializers.ModelSerializer):
    is_reserved = serializers.SerializerMethodField()

    class Meta:
        model = PickupSlot
        fields = ['pickup_id', 'pickup_time', 'is_reserved']

    def get_is_reserved(self, obj):
        # 이 슬롯에 연결된 주문이 있으면 예약된 것이다.
        try:
            obj.order
            return True
        except ObjectDoesNotExist:
            return False


class MaterialDetailSerializer(MaterialSerializer):
    """자재 상세 응답용: 목록 응답 + pickup_slots"""

    pickup_slots = serializers.SerializerMethodField()

    class Meta(MaterialSerializer.Meta):
        fields = MaterialSerializer.Meta.fields + ['pickup_slots']

    def get_pickup_slots(self, obj):
        return PickupSlotSerializer(get_upcoming_slots(obj), many=True).data


def format_time(dt):
    return timezone.localtime(dt).strftime('%Y-%m-%d %H:%M')


class PickupSlotCreateSerializer(serializers.Serializer):
    """수거 슬롯 등록 요청용: {"pickup_times": ["...", "..."]}"""

    pickup_times = serializers.ListField(
        child=serializers.DateTimeField(), allow_empty=False
    )

    def validate_pickup_times(self, times):
        material = self.context['material']
        now = timezone.now()

        past = [t for t in times if t <= now]
        if past:
            raise serializers.ValidationError(
                f'지난 시간은 등록할 수 없습니다: {", ".join(format_time(t) for t in past)}'
            )

        seen, duplicated = set(), []
        for t in times:
            if t in seen:
                duplicated.append(t)
            seen.add(t)
        if duplicated:
            raise serializers.ValidationError(
                f'요청 안에 같은 시간이 중복되어 있습니다: {", ".join(format_time(t) for t in duplicated)}'
            )

        existing = PickupSlot.objects.filter(
            material=material, pickup_time__in=times
        ).values_list('pickup_time', flat=True)
        if existing:
            raise serializers.ValidationError(
                f'이미 등록된 수거 시간입니다: {", ".join(format_time(t) for t in existing)}'
            )

        return sorted(times)

    def create(self, validated_data):
        material = self.context['material']
        try:
            # 전부 저장하거나, 하나라도 실패하면 전부 취소한다.
            with transaction.atomic():
                return [
                    PickupSlot.objects.create(material=material, pickup_time=t)
                    for t in validated_data['pickup_times']
                ]
        except IntegrityError:
            # 검사와 저장 사이에 다른 요청이 같은 시간을 먼저 넣은 경우
            # (DB의 uq_slot_material_time 오류를 한국어로 바꿔 돌려준다)
            raise serializers.ValidationError(
                {'pickup_times': ['이미 등록된 수거 시간이 있습니다. 다시 확인해 주세요.']}
            )


PHOTO_EXTENSIONS = {'.jpg', '.jpeg', '.png', '.webp'}
PHOTO_MAX_SIZE = 10 * 1024 * 1024  # 10MB
TIMESALE_FIELDS = ['start_price', 'min_price', 'drop_per_hour', 'start_at', 'deadline']


class MaterialCreateSerializer(serializers.ModelSerializer):
    """자재 등록 요청용 (multipart/form-data)

    타임세일 정보는 multipart에서 다루기 쉽게 같은 단계(평평한 필드)로 받는다.
    """

    photo = serializers.ImageField(write_only=True)
    quantity = serializers.IntegerField(min_value=1)
    weight_kg = serializers.DecimalField(
        max_digits=8, decimal_places=2, min_value=Decimal('0.01')
    )
    origin_price = serializers.IntegerField(required=False, allow_null=True, min_value=0)
    price = serializers.IntegerField(required=False, allow_null=True, min_value=0)

    # 타임세일 정보 (sale_type이 TIMESALE일 때만 필수)
    start_price = serializers.IntegerField(required=False, min_value=0)
    min_price = serializers.IntegerField(required=False, min_value=0)
    drop_per_hour = serializers.IntegerField(required=False, min_value=1)
    start_at = serializers.DateTimeField(required=False)
    deadline = serializers.DateTimeField(required=False)

    class Meta:
        model = Material
        fields = [
            'name', 'category', 'sale_type', 'quantity', 'weight_kg',
            'origin_price', 'price', 'photo', 'pickup_location',
            *TIMESALE_FIELDS,
        ]

    def validate_photo(self, photo):
        ext = os.path.splitext(photo.name)[1].lower()
        if ext not in PHOTO_EXTENSIONS:
            raise serializers.ValidationError('사진은 jpg, jpeg, png, webp 파일만 올릴 수 있습니다.')
        if photo.size > PHOTO_MAX_SIZE:
            raise serializers.ValidationError('사진은 10MB 이하만 올릴 수 있습니다.')
        return photo

    def validate(self, attrs):
        if attrs['sale_type'] == 'FIXED':
            if attrs.get('price') is None:
                raise serializers.ValidationError({'price': ['정가 자재는 판매 가격이 필수입니다.']})
            # 정가 자재는 타임세일 정보를 쓰지 않는다.
            for field in TIMESALE_FIELDS:
                attrs.pop(field, None)
            return attrs

        # TIMESALE: 가격은 timesale 테이블로 계산하므로 price는 비워 둔다.
        attrs['price'] = None

        missing = {
            field: ['타임세일 자재는 필수입니다.']
            for field in TIMESALE_FIELDS if attrs.get(field) is None
        }
        if missing:
            raise serializers.ValidationError(missing)

        errors = {}
        if attrs['min_price'] > attrs['start_price']:
            errors['min_price'] = ['최저가는 시작가보다 클 수 없습니다.']
        if attrs['deadline'] <= attrs['start_at']:
            errors['deadline'] = ['마감 시간은 시작 시간보다 뒤여야 합니다.']
        elif attrs['deadline'] <= timezone.now():
            errors['deadline'] = ['마감 시간은 지금보다 뒤여야 합니다.']
        if errors:
            raise serializers.ValidationError(errors)
        return attrs

    def create(self, validated_data):
        photo = validated_data.pop('photo')
        timesale_data = {
            field: validated_data.pop(field)
            for field in TIMESALE_FIELDS if field in validated_data
        }
        seller = self.context['request'].user

        # 0) Vision AI 상태 등급 (vision.py, 판정하지 못하면 None)
        grade = judge_grade(photo)

        # 1) 사진 파일 저장 (이름은 겹치지 않게 uuid로 새로 만든다)
        ext = os.path.splitext(photo.name)[1].lower()
        photo_path = default_storage.save(f'materials/{uuid.uuid4().hex}{ext}', photo)

        try:
            # 2) material, timesale을 한 번에 저장 (하나라도 실패하면 둘 다 취소)
            with transaction.atomic():
                material = Material.objects.create(
                    seller_company=seller,
                    photo=photo_path,
                    condition_grade=grade,
                    **validated_data,
                )
                if timesale_data:
                    TimeSale.objects.create(material=material, **timesale_data)
        except Exception:
            # DB 저장이 실패하면 이미 저장한 사진도 지운다.
            default_storage.delete(photo_path)
            raise

        return material