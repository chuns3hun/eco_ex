from django.contrib.auth.hashers import make_password
from rest_framework import serializers

from .models import CompanyMember, IndividualMember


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