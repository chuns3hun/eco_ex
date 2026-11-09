from rest_framework.permissions import BasePermission

from .models import CompanyMember


class IsCompanyMember(BasePermission):
    """로그인한 회원이 기업 회원일 때만 통과시킨다."""

    message = '기업 회원만 자재를 등록할 수 있습니다.'

    def has_permission(self, request, view):
        # MemberJWTAuthentication이 토큰을 보고 request.user에
        # CompanyMember 또는 IndividualMember를 넣어 준다.
        return isinstance(request.user, CompanyMember)
