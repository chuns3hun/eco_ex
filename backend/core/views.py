from django.contrib.auth.hashers import check_password
from django.db import connection
from django.http import JsonResponse
from rest_framework import status
from rest_framework.decorators import api_view, authentication_classes, permission_classes
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from .authentication import MEMBER_MODELS, create_tokens
from .models import CompanyMember, Material
from .permissions import IsCompanyMember, IsMaterialSeller
from .pricing import on_sale
from .serializers import (
    CompanySignupSerializer,
    IndividualSignupSerializer,
    LoginSerializer,
    MaterialCreateSerializer,
    MaterialDetailSerializer,
    MaterialSerializer,
    PickupSlotCreateSerializer,
    PickupSlotSerializer,
    get_upcoming_slots,
)


def material_not_found():
    return Response(
        {'detail': '자재를 찾을 수 없습니다.'},
        status=status.HTTP_404_NOT_FOUND,
    )


def deadline_order(material):
    """마감 임박순 정렬 기준: 타임세일은 마감이 빠른 것부터, 정가 자재는 맨 뒤"""
    if material.sale_type == 'FIXED':
        return (1, 0)
    return (0, material.timesale.deadline.timestamp())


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
@authentication_classes([])  # 남아 있는 옛 토큰이 붙어 와도 검사하지 않는다
@permission_classes([AllowAny])
def company_signup(request):
    serializer = CompanySignupSerializer(data=request.data)
    serializer.is_valid(raise_exception=True)
    serializer.save()
    return Response(serializer.data, status=status.HTTP_201_CREATED)


@api_view(['POST'])
@authentication_classes([])  # 남아 있는 옛 토큰이 붙어 와도 검사하지 않는다
@permission_classes([AllowAny])
def individual_signup(request):
    serializer = IndividualSignupSerializer(data=request.data)
    serializer.is_valid(raise_exception=True)
    serializer.save()
    return Response(serializer.data, status=status.HTTP_201_CREATED)


@api_view(['POST'])
@authentication_classes([])  # 남아 있는 옛 토큰이 붙어 와도 검사하지 않는다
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


class MaterialListCreateView(APIView):
    """GET: 자재 목록 (누구나)
    POST: 자재 등록 (기업 회원만, multipart/form-data)
    """

    def get_permissions(self):
        # 같은 주소라도 요청 방식에 따라 권한을 다르게 준다.
        if self.request.method == 'POST':
            return [IsAuthenticated(), IsCompanyMember()]
        return [AllowAny()]

    def post(self, request):
        serializer = MaterialCreateSerializer(
            data=request.data, context={'request': request}
        )
        serializer.is_valid(raise_exception=True)
        material = serializer.save()

        # 응답은 조회 API와 같은 모양으로 돌려준다.
        response = MaterialSerializer(material, context={'request': request})
        return Response(response.data, status=status.HTTP_201_CREATED)

    def get(self, request):
        # 판매 중인 자재만 (수량이 남아 있고, 정가이거나 마감 전인 타임세일), 최근 등록 순
        materials = on_sale(
            Material.objects.select_related('seller_company', 'timesale')
        ).order_by('-material_id')

        category = request.query_params.get('category')
        if category:
            materials = materials.filter(category=category)

        sale_type = request.query_params.get('sale_type')
        if sale_type:
            materials = materials.filter(sale_type=sale_type)

        # 상품명 검색 (자재 검색)
        q = request.query_params.get('q')
        if q:
            materials = materials.filter(name__icontains=q)

        # 그 판매자의 자재만 (판매자 프로필 "판매 상품 보기"). 숫자가 아니면 빈 목록
        seller = request.query_params.get('seller')
        if seller:
            if seller.isdigit():
                materials = materials.filter(seller_company_id=seller)
            else:
                materials = materials.none()

        # 마감 임박순: DB에서 거른 뒤 파이썬에서 정렬 (자재 수가 적어 충분하다)
        if request.query_params.get('sort') == 'deadline':
            materials = sorted(materials, key=deadline_order)

        serializer = MaterialSerializer(
            materials, many=True, context={'request': request}
        )
        return Response(serializer.data)


class MaterialDetailView(APIView):
    """GET: 자재 상세 (누구나). 수량 0이나 마감된 자재도 보여 준다."""

    permission_classes = [AllowAny]

    def get(self, request, material_id):
        material = (
            Material.objects
            .select_related('seller_company', 'timesale')
            .filter(pk=material_id)
            .first()
        )
        if material is None:
            return material_not_found()

        serializer = MaterialDetailSerializer(material, context={'request': request})
        return Response(serializer.data)


class PickupSlotListCreateView(APIView):
    """GET: 자재의 수거 슬롯 목록 (누구나, 지난 시간 제외, 시간순)
    POST: 수거 슬롯 등록 (그 자재를 올린 판매자만)
    """

    def get_permissions(self):
        if self.request.method == 'POST':
            return [IsAuthenticated(), IsMaterialSeller()]
        return [AllowAny()]

    def get(self, request, material_id):
        material = Material.objects.filter(pk=material_id).first()
        if material is None:
            return material_not_found()

        slots = get_upcoming_slots(material)
        return Response(PickupSlotSerializer(slots, many=True).data)

    def post(self, request, material_id):
        material = Material.objects.filter(pk=material_id).first()
        if material is None:
            return material_not_found()

        # IsMaterialSeller로 "이 자재의 판매자인지" 확인 (아니면 403)
        self.check_object_permissions(request, material)

        serializer = PickupSlotCreateSerializer(
            data=request.data, context={'material': material}
        )
        serializer.is_valid(raise_exception=True)
        slots = serializer.save()
        return Response(
            PickupSlotSerializer(slots, many=True).data,
            status=status.HTTP_201_CREATED,
        )