from django.contrib.auth.hashers import make_password
from django.core.exceptions import ObjectDoesNotExist
from django.core.files.storage import default_storage
from django.utils import timezone
from rest_framework import serializers

from .models import CompanyMember, IndividualMember, Material, TimeSale
from .pricing import get_current_price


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