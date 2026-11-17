"""서버 테스트. `python manage.py test core`로 돌린다. (SQLite, config/settings.py 맨 아래)

여기에는 여러 테스트 파일이 같이 쓰는 "예시 데이터 만들기" 함수만 둔다.
"""
import io
from datetime import timedelta

from django.contrib.auth.hashers import make_password
from django.core.files.uploadedfile import SimpleUploadedFile
from django.utils import timezone
from PIL import Image
from rest_framework.test import APIClient

from core.authentication import create_tokens
from core.models import (
    CompanyMember, IndividualMember, Material, Order, Payment, PickupSlot, TimeSale,
)
from core.order_serializers import buyer_fields, make_qr_code

PASSWORD = 'password123'


def make_company(email='green@example.com', name='(주)그린전시', number='1234567890'):
    return CompanyMember.objects.create(
        company_name=name, business_number=number, manager_name='김담당',
        industry='전시', email=email, password_hash=make_password(PASSWORD),
    )


def make_individual(email='eco@example.com', name='김에코'):
    return IndividualMember.objects.create(
        name=name, email=email, password_hash=make_password(PASSWORD),
    )


def client_for(member=None):
    """로그인한 회원의 토큰을 붙인 요청 도구. member가 없으면 로그인 안 한 상태"""
    client = APIClient()
    if member is not None:
        member_type = 'company' if isinstance(member, CompanyMember) else 'individual'
        access = create_tokens(member_type, member.pk)['access']
        client.credentials(HTTP_AUTHORIZATION=f'Bearer {access}')
    return client


def make_material(seller, name='MDF 합판 패널', category='목재', quantity=10, price=10000):
    """정가 자재 하나"""
    return Material.objects.create(
        seller_company=seller, name=name, category=category, sale_type='FIXED',
        quantity=quantity, weight_kg='12.50', origin_price=price * 2, price=price,
        photo='materials/test.jpg', pickup_location='KINTEX 제1전시장 4홀',
    )


def make_timesale(seller, name='전시용 냉장고', hours_ago=3, hours_left=5, quantity=2):
    """타임세일 자재 하나: 시작가 250,000원, 1시간에 10,000원씩, 최저가 100,000원"""
    material = Material.objects.create(
        seller_company=seller, name=name, category='가전', sale_type='TIMESALE',
        quantity=quantity, weight_kg='90.00', origin_price=900000, price=None,
        photo='materials/test.jpg', pickup_location='SETEC 제2전시장',
    )
    now = timezone.now()
    TimeSale.objects.create(
        material=material, start_price=250000, min_price=100000, drop_per_hour=10000,
        start_at=now - timedelta(hours=hours_ago, minutes=1),
        deadline=now + timedelta(hours=hours_left),
    )
    return material


def make_slot(material, hours_from_now):
    time = timezone.now() + timedelta(hours=hours_from_now)
    return PickupSlot.objects.create(material=material, pickup_time=time)


def photo_file(name='photo.jpg'):
    """업로드용 작은 사진 (Pillow로 바로 만든다)"""
    data = io.BytesIO()
    Image.new('RGB', (10, 10), 'green').save(data, format='JPEG')
    return SimpleUploadedFile(name, data.getvalue(), content_type='image/jpeg')


def make_order(material, buyer, hours_from_now=24, status='WAITING', quantity=1):
    """주문 하나 (+ 그 주문의 수거 슬롯, 결제, QR 번호)"""
    slot = make_slot(material, hours_from_now)
    order = Order.objects.create(
        material=material, pickup=slot, quantity=quantity, order_price=10000 * quantity,
        order_status=status, **buyer_fields(buyer),
    )
    order.qr_code = make_qr_code(order)
    order.save()
    Payment.objects.create(order=order, payment_amount=order.order_price, payment_method='CARD')
    return order
