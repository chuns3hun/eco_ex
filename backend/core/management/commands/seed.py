"""발표용 테스트 데이터 넣기: python manage.py seed (PRD 05 3-g)

앱 더미(DummyAccountStore, DummyMaterialStore, DummyOrderStore)와 같은 데이터를 DB에 넣는다.
서버 모드로 바꿔도 화면이 더미 때와 같게 보인다. 시각은 명령을 실행한 때 기준이다.
다시 실행하면 예시 계정 2개가 만든 자재·슬롯·주문·결제·후기를 모두 지우고 새로 넣는다.
"""
from datetime import datetime, time, timedelta
from pathlib import Path

from django.conf import settings
from django.contrib.auth.hashers import make_password
from django.core.files import File
from django.core.files.storage import default_storage
from django.core.management.base import BaseCommand
from django.db import transaction
from django.db.models import Q
from django.utils import timezone

from core.models import (
    CompanyMember, IndividualMember, Material, Order, Payment, PickupSlot, Review, TimeSale,
)
from core.order_serializers import make_qr_code
from core.pricing import get_current_price

PASSWORD = 'test1234'
KINTEX = 'KINTEX 제1전시장 4홀'
COEX = 'COEX A홀'
SETEC = 'SETEC 제2전시장'

# 예시 자재 6개 (앱 홈 PRD 3-j 표). 타임세일 시각은 "지금부터 몇 시간"
# (이름, 카테고리, 등급, 수량, 중량, 장소, 원가, 정가 또는 타임세일)
MATERIALS = [
    ('MDF 합판 패널', '목재', 'A', 24, '180.00', KINTEX, 480000, {'price': 264000}),
    ('알루미늄 트러스', '금속', None, 12, '120.00', COEX, 1320000, {'price': 726000}),
    ('전시용 냉장고', '가전', 'B', 2, '90.00', SETEC, 900000,
     {'start': 250000, 'min': 100000, 'drop': 10000, 'start_hours': -13, 'end_hours': 5}),
    ('LED 스포트라이트', '가전', 'A', 12, '6.00', KINTEX, 300000,
     {'start': 180000, 'min': 50000, 'drop': 5000, 'start_hours': -19, 'end_hours': 20 * 24}),
    ('물류 팔레트', '물류', 'C', 0, '25.00', KINTEX, 50000, {'price': 30000}),  # 팔림
    ('전시 부스 의자', '가구', 'B', 10, '40.00', COEX, 80000,
     {'start': 50000, 'min': 20000, 'drop': 1000, 'start_hours': -48, 'end_hours': -1}),  # 마감
]

# 예시 자재 사진: backend/seed_photos/<이름>.png → 업로드 폴더의 materials/seed-<이름>.png
PHOTO_DIR = Path(settings.BASE_DIR) / 'seed_photos'
PHOTOS = {
    'MDF 합판 패널': 'mdf', '알루미늄 트러스': 'truss', '전시용 냉장고': 'fridge',
    'LED 스포트라이트': 'led', '물류 팔레트': 'pallet', '전시 부스 의자': 'chair',
}


def seed_photo(name):
    """예시 사진을 판매 등록 사진과 같은 저장소(MEDIA_ROOT)에 정해진 이름으로 복사한다.
    같은 이름을 먼저 지우고 저장해서 seed를 여러 번 돌려도 쌓이지 않는다.
    사진 파일이 없으면 ''(사진 없음)"""
    source = PHOTO_DIR / f'{PHOTOS.get(name)}.png'
    if not source.exists():
        return ''
    path = f'materials/seed-{PHOTOS[name]}.png'
    default_storage.delete(path)  # 없으면 아무 일도 안 한다
    with source.open('rb') as f:
        return default_storage.save(path, File(f))


# 예시 주문 4개: (자재 번호 1~4, 수량, 상태, 후기). 구매자는 김에코, 카드 결제
ORDERS = [
    (1, 2, 'WAITING', False),
    (2, 1, 'PICKING_UP', False),
    (3, 1, 'COMPLETED', False),
    (4, 2, 'COMPLETED', True),
]


class Command(BaseCommand):
    help = '발표용 예시 계정 2개, 자재 6개, 수거 슬롯, 주문 4개를 넣는다.'

    @transaction.atomic
    def handle(self, *args, **options):
        person, company = self.make_accounts()
        self.delete_old(person, company)
        materials = self.make_materials(company)
        slots = self.make_slots(materials)
        self.make_orders(person, materials, slots)
        self.stdout.write(self.style.SUCCESS(
            f'예시 데이터를 넣었습니다: 자재 {len(materials)}개, 주문 {len(ORDERS)}개 '
            f'(personal@ecoex.com / company@ecoex.com, 비밀번호 {PASSWORD})'
        ))

    def make_accounts(self):
        """예시 계정 2개. 이미 있으면 그대로 쓰되, 비밀번호는 늘 test1234로 다시 맞춘다.
        (예전에 다른 비밀번호로 만든 계정이 있어도 발표 계정으로 로그인되게)"""
        person, _ = IndividualMember.objects.get_or_create(
            email='personal@ecoex.com',
            defaults={'name': '김에코'},
        )
        company, _ = CompanyMember.objects.get_or_create(
            email='company@ecoex.com',
            defaults={
                'company_name': '(주)그린전시', 'business_number': '1234567890',
                'manager_name': '박대표', 'industry': '공간 · 인테리어 전시',
            },
        )
        for member in (person, company):
            member.password_hash = make_password(PASSWORD)
            member.save(update_fields=['password_hash'])
        return person, company

    def delete_old(self, person, company):
        """예시 계정이 만든 데이터를 지운다. DB가 PROTECT라 후기 → 결제 → 주문 → 슬롯 → 자재 순서로"""
        orders = Order.objects.filter(
            Q(material__seller_company=company) | Q(buyer_company=company)
            | Q(buyer_individual=person)
        )
        Review.objects.filter(order__in=orders).delete()
        Payment.objects.filter(order__in=orders).delete()
        orders.delete()
        materials = Material.objects.filter(seller_company=company)
        PickupSlot.objects.filter(material__in=materials).delete()
        TimeSale.objects.filter(material__in=materials).delete()
        materials.delete()

    def make_materials(self, company):
        now = timezone.now()
        materials = []
        for name, category, grade, quantity, weight, location, origin, sale in MATERIALS:
            material = Material.objects.create(
                seller_company=company, name=name, category=category, condition_grade=grade,
                sale_type='FIXED' if 'price' in sale else 'TIMESALE',
                quantity=quantity, weight_kg=weight, origin_price=origin,
                price=sale.get('price'), photo=seed_photo(name), pickup_location=location,
            )
            if 'start' in sale:
                TimeSale.objects.create(
                    material=material, start_price=sale['start'], min_price=sale['min'],
                    drop_per_hour=sale['drop'],
                    start_at=now + timedelta(hours=sale['start_hours']),
                    deadline=now + timedelta(hours=sale['end_hours']),
                )
            materials.append(material)
        return materials

    def make_slots(self, materials):
        """자재 1~4번에 3개씩. 14시는 예시 주문이 쓴다.
        자재 1·2번: 내일 14·15·16시 / 자재 3·4번: 어제 14시 + 내일 15·16시 (수거 완료라서)
        돌려주는 값: 자재마다 14시 슬롯
        """
        today = timezone.localdate()

        def at(days, hour):
            return timezone.make_aware(datetime.combine(today + timedelta(days=days), time(hour)))

        first_slots = []
        for number, material in enumerate(materials[:4], start=1):
            first_day = 1 if number <= 2 else -1
            first_slots.append(
                PickupSlot.objects.create(material=material, pickup_time=at(first_day, 14))
            )
            PickupSlot.objects.create(material=material, pickup_time=at(1, 15))
            PickupSlot.objects.create(material=material, pickup_time=at(1, 16))
        return first_slots

    def make_orders(self, person, materials, slots):
        for number, quantity, status, reviewed in ORDERS:
            material, slot = materials[number - 1], slots[number - 1]
            if material.sale_type == 'FIXED':
                unit_price = material.price
            else:
                unit_price = get_current_price(material.timesale)
            order = Order.objects.create(
                material=material, pickup=slot, buyer_individual=person,
                quantity=quantity, order_price=unit_price * quantity, order_status=status,
            )
            # 번호가 생긴 뒤 QR 번호를 만들고, 주문 시각은 수거 하루 전으로 둔다 (앱 더미와 같음)
            order.qr_code = make_qr_code(order)
            order.ordered_at = slot.pickup_time - timedelta(days=1)
            order.save()
            Payment.objects.create(
                order=order, payment_amount=order.order_price, payment_method='CARD'
            )
            if reviewed:
                Review.objects.create(
                    order=order, rating=5, content='사진과 상태가 같고 수거 시간도 정확했어요.'
                )
