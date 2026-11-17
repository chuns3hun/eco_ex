"""새 API 8개: 주문·결제·수거(#11~#15), 후기·판매자(#16, #18, #19)

회원·자재 API는 v1 views.py에 있다. 실패는 DRF 기본 모양으로 던진다.
- 400 ValidationError / 403 PermissionDenied / 404 NotFound → {"detail": "문구"} 또는 {"칸": ["문구"]}
"""
from rest_framework import status
from rest_framework.decorators import api_view, permission_classes
from rest_framework.exceptions import NotFound, PermissionDenied
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response

from .models import CompanyMember, Order, Review
from .order_serializers import (
    OrderCreateSerializer,
    OrderSerializer,
    ReviewCreateSerializer,
    ReviewSerializer,
    bad_request,
    buyer_fields,
    field_error,
    has_review,
    seller_profile,
)

ORDER_RELATED = [
    'material__seller_company', 'pickup', 'payment', 'buyer_company', 'buyer_individual',
]


def find_order(**condition):
    """주문 하나. 없으면 404"""
    order = Order.objects.select_related(*ORDER_RELATED).filter(**condition).first()
    if order is None:
        raise NotFound('주문을 찾을 수 없습니다.')
    return order


def is_buyer(order, member):
    """로그인한 회원이 이 주문을 산 사람인지"""
    if isinstance(member, CompanyMember):
        return order.buyer_company_id == member.pk
    return order.buyer_individual_id == member.pk


def is_seller(order, member):
    """로그인한 회원이 이 주문 자재를 판 기업인지"""
    return isinstance(member, CompanyMember) and order.material.seller_company_id == member.pk


def order_response(order, request, code=status.HTTP_200_OK):
    return Response(OrderSerializer(order, context={'request': request}).data, status=code)


@api_view(['GET', 'POST'])
@permission_classes([IsAuthenticated])
def orders(request):
    """GET #12 내가 산 주문 (최근 순) / POST #11 주문·결제"""
    if request.method == 'POST':
        serializer = OrderCreateSerializer(data=request.data, context={'request': request})
        serializer.is_valid(raise_exception=True)
        order = serializer.save()
        return order_response(find_order(pk=order.pk), request, status.HTTP_201_CREATED)

    mine = (
        Order.objects.select_related(*ORDER_RELATED)
        .filter(**buyer_fields(request.user))
        .order_by('-order_id')
    )
    return Response(OrderSerializer(mine, many=True, context={'request': request}).data)


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def order_detail(request, order_id):
    """#13 주문 상세: 산 사람이나 그 자재를 판 기업만"""
    order = find_order(pk=order_id)
    if not (is_buyer(order, request.user) or is_seller(order, request.user)):
        raise PermissionDenied('내 주문만 볼 수 있습니다.')
    return order_response(order, request)


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def order_scan(request):
    """#14 판매자가 QR을 찍으면: 대기 → 수거 중"""
    qr_code = request.data.get('qr_code')
    if not qr_code:
        raise field_error('qr_code', 'QR 번호를 보내 주세요.')
    order = find_order(qr_code=qr_code)
    if not is_seller(order, request.user):
        raise PermissionDenied('내가 판매한 자재의 주문만 확인할 수 있습니다.')
    if order.order_status != 'WAITING':
        raise bad_request('대기 중인 주문만 수거를 시작할 수 있습니다.')
    order.order_status = 'PICKING_UP'
    order.save(update_fields=['order_status'])
    return order_response(order, request)


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def order_complete(request, order_id):
    """#15 구매자가 "현장 수거 완료": 수거 중 → 수거 완료 (대기에서 건너뛰지 않는다)"""
    order = find_order(pk=order_id)
    if not is_buyer(order, request.user):
        raise PermissionDenied('내 주문만 완료할 수 있습니다.')
    if order.order_status != 'PICKING_UP':
        raise bad_request('수거 중인 주문만 완료할 수 있습니다.')
    order.order_status = 'COMPLETED'
    order.save(update_fields=['order_status'])
    return order_response(order, request)


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def order_review(request, order_id):
    """#16 후기 쓰기: 수거 완료된 내 주문에 한 번만"""
    order = find_order(pk=order_id)
    if not is_buyer(order, request.user):
        raise PermissionDenied('내 주문에만 후기를 쓸 수 있습니다.')
    if order.order_status != 'COMPLETED':
        raise bad_request('수거가 완료된 주문만 후기를 쓸 수 있습니다.')
    if has_review(order):
        raise bad_request('이미 후기를 쓴 주문입니다.')

    serializer = ReviewCreateSerializer(data=request.data, context={'order': order})
    serializer.is_valid(raise_exception=True)
    review = serializer.save()
    return Response(ReviewSerializer(review).data, status=status.HTTP_201_CREATED)


def find_seller(company_id):
    seller = CompanyMember.objects.filter(pk=company_id).first()
    if seller is None:
        raise NotFound('판매자를 찾을 수 없습니다.')
    return seller


@api_view(['GET'])
@permission_classes([AllowAny])
def seller_detail(request, company_id):
    """#18 판매자 프로필 (누구나)"""
    return Response(seller_profile(find_seller(company_id)))


@api_view(['GET'])
@permission_classes([AllowAny])
def seller_reviews(request, company_id):
    """#19 판매자가 받은 후기 (누구나, 최근 순)"""
    seller = find_seller(company_id)
    reviews = (
        Review.objects
        .select_related('order__material__seller_company', 'order__buyer_company',
                        'order__buyer_individual')
        .filter(order__material__seller_company=seller)
        .order_by('-created_at', '-review_id')
    )
    return Response(ReviewSerializer(reviews, many=True).data)
