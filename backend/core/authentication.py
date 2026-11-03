from rest_framework_simplejwt.authentication import JWTAuthentication
from rest_framework_simplejwt.exceptions import AuthenticationFailed
from rest_framework_simplejwt.tokens import RefreshToken

from .models import CompanyMember, IndividualMember

MEMBER_MODELS = {
    'company': CompanyMember,
    'individual': IndividualMember,
}


def create_tokens(member_type, member_id):
    refresh = RefreshToken()
    refresh['member_type'] = member_type
    refresh['member_id'] = member_id
    return {
        'refresh': str(refresh),
        'access': str(refresh.access_token),
    }


class MemberJWTAuthentication(JWTAuthentication):
    def get_user(self, validated_token):
        member_type = validated_token.get('member_type')
        member_id = validated_token.get('member_id')
        model = MEMBER_MODELS.get(member_type)

        if model is None or member_id is None:
            raise AuthenticationFailed('토큰에 회원 정보가 없습니다.')

        try:
            return model.objects.get(pk=member_id)
        except model.DoesNotExist:
            raise AuthenticationFailed('회원을 찾을 수 없습니다.')