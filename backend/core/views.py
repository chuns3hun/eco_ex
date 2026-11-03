from django.contrib.auth.hashers import check_password
from django.db import connection
from django.http import JsonResponse
from rest_framework import status
from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response

from .authentication import MEMBER_MODELS, create_tokens
from .models import CompanyMember
from .serializers import (
    CompanySignupSerializer,
    IndividualSignupSerializer,
    LoginSerializer,
)


def health(request):
    return JsonResponse({'status': 'ok'})


def health_db(request):
    try:
        with connection.cursor() as cursor:
            cursor.execute('SHOW TABLES')
            tables = [row[0] for row in cursor.fetchall()]
        return JsonResponse({'status': 'ok', 'tables': tables})
    except Exception as e:
        return JsonResponse({'status': 'error', 'message': str(e)}, status=500)


@api_view(['POST'])
@permission_classes([AllowAny])
def company_signup(request):
    serializer = CompanySignupSerializer(data=request.data)
    serializer.is_valid(raise_exception=True)
    serializer.save()
    return Response(serializer.data, status=status.HTTP_201_CREATED)


@api_view(['POST'])
@permission_classes([AllowAny])
def individual_signup(request):
    serializer = IndividualSignupSerializer(data=request.data)
    serializer.is_valid(raise_exception=True)
    serializer.save()
    return Response(serializer.data, status=status.HTTP_201_CREATED)


@api_view(['POST'])
@permission_classes([AllowAny])
def login(request):
    serializer = LoginSerializer(data=request.data)
    serializer.is_valid(raise_exception=True)

    member_type = serializer.validated_data['member_type']
    email = serializer.validated_data['email']
    password = serializer.validated_data['password']

    model = MEMBER_MODELS[member_type]
    member = model.objects.filter(email=email).first()

    if member is None or not check_password(password, member.password_hash):
        return Response(
            {'detail': '이메일 또는 비밀번호가 올바르지 않습니다.'},
            status=status.HTTP_401_UNAUTHORIZED,
        )

    name = member.company_name if member_type == 'company' else member.name
    tokens = create_tokens(member_type, member.pk)
    return Response({
        **tokens,
        'member_type': member_type,
        'member_id': member.pk,
        'name': name,
    })


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def me(request):
    member = request.user
    if isinstance(member, CompanyMember):
        return Response({
            'member_type': 'company',
            **CompanySignupSerializer(member).data,
        })
    return Response({
        'member_type': 'individual',
        **IndividualSignupSerializer(member).data,
    })