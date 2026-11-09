from rest_framework.permissions import BasePermission

from .models import CompanyMember


class IsCompanyMember(BasePermission):
    """로그인한 회원이 기업 회원일 때만 통과시킨다."""

    message = '기업 회원만 자재를 등록할 수 있습니다.'

    def has_permission(self, request, view):
        # MemberJWTAuthentication이 토큰을 보고 request.user에
        # CompanyMember 또는 IndividualMember를 넣어 준다.
        return isinstance(request.user, CompanyMember)


class IsMaterialSeller(BasePermission):
    """그 자재를 올린 기업 회원일 때만 통과시킨다. (자재 객체를 보고 판단)"""

    message = '자재를 등록한 판매자만 수거 시간을 등록할 수 있습니다.'

    def has_object_permission(self, request, view, material):
        return (
            isinstance(request.user, CompanyMember)
            and material.seller_company_id == request.user.company_id
        )
