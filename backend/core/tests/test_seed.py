"""seed 명령과 새 응답 모양 테스트: 예시 데이터로 주문·후기·판매자 응답을 확인한다."""
import io
import re
from unittest.mock import patch

from django.conf import settings
from django.contrib.auth.hashers import check_password, make_password
from django.core.files.storage import default_storage
from django.core.management import call_command
from django.test import TestCase

from core.models import CompanyMember, IndividualMember, Material, Order, Review
from core.order_serializers import OrderSerializer, ReviewSerializer, hide_name, seller_profile

from . import client_for, make_company, make_material


SEED_PHOTOS = [f'seed-{key}.png' for key in ('mdf', 'truss', 'fridge', 'led', 'pallet', 'chair')]


def seed():
    call_command('seed', stdout=io.StringIO())


def tearDownModule():
    # 테스트 업로드 폴더(media/test)에 복사한 예시 사진 6장만 지운다
    for name in SEED_PHOTOS:
        default_storage.delete(f'materials/{name}')


class SeedTest(TestCase):
    def setUp(self):
        seed()
        self.company = CompanyMember.objects.get(email='company@ecoex.com')
        self.person = IndividualMember.objects.get(email='personal@ecoex.com')

    def test_accounts(self):
        self.assertTrue(check_password('test1234', self.person.password_hash))
        self.assertEqual(self.company.company_name, '(주)그린전시')

    def test_home_list_is_same_as_app_dummy(self):
        names = [m['name'] for m in client_for().get('/api/v1/materials/').json()]
        # 팔린 팔레트, 마감된 의자는 빠지고 최근 등록 순
        self.assertEqual(names, ['LED 스포트라이트', '전시용 냉장고', '알루미늄 트러스', 'MDF 합판 패널'])

    def test_orders(self):
        orders = Order.objects.order_by('order_id')
        self.assertEqual(
            [(o.material.name, o.quantity, o.order_status) for o in orders],
            [('MDF 합판 패널', 2, 'WAITING'), ('알루미늄 트러스', 1, 'PICKING_UP'),
             ('전시용 냉장고', 1, 'COMPLETED'), ('LED 스포트라이트', 2, 'COMPLETED')],
        )
        # 1개 가격 × 수량. 타임세일은 지금 가격 (냉장고 250,000 − 13시간 × 10,000)
        self.assertEqual([o.order_price for o in orders], [528000, 726000, 120000, 170000])
        for order in orders:
            self.assertRegex(order.qr_code, rf'^EX-\d{{6}}-{order.order_id:04d}$')
            self.assertEqual(order.payment.payment_amount, order.order_price)

    def test_password_is_reset(self):
        # 예시 계정 비밀번호가 바뀌어 있어도 seed를 다시 하면 test1234로 돌아온다
        self.person.password_hash = make_password('other-password')
        self.person.save()

        seed()

        self.person.refresh_from_db()
        self.assertTrue(check_password('test1234', self.person.password_hash))

    def test_photos(self):
        # 예시 자재 6개에 seed_photos의 사진이 정해진 이름으로 붙는다
        photos = dict(Material.objects.values_list('name', 'photo'))
        self.assertEqual(photos['MDF 합판 패널'], 'materials/seed-mdf.png')
        self.assertEqual(photos['전시 부스 의자'], 'materials/seed-chair.png')
        self.assertTrue(all(default_storage.exists(path) for path in photos.values()))

        # 다시 돌려도 같은 이름에 덮어써서 사진 파일이 쌓이지 않는다
        seed()
        _, files = default_storage.listdir('materials')
        self.assertEqual(sorted(f for f in files if f.startswith('seed-')), sorted(SEED_PHOTOS))

        # 사진 파일이 없으면 사진 없이 만든다
        with patch('core.management.commands.seed.PHOTO_DIR', settings.BASE_DIR / 'no-such-dir'):
            seed()
        self.assertEqual(set(Material.objects.values_list('photo', flat=True)), {''})

    def test_run_again(self):
        other = make_company(email='other@example.com', number='1111111111')
        make_material(other, name='팀원 자재')

        seed()  # 다시 실행

        self.assertEqual(Material.objects.filter(seller_company=self.company).count(), 6)
        self.assertEqual(Order.objects.count(), 4)
        self.assertEqual(Review.objects.count(), 1)
        self.assertTrue(Material.objects.filter(name='팀원 자재').exists())  # 다른 계정은 그대로


class ResponseShapeTest(TestCase):
    def setUp(self):
        seed()

    def test_order(self):
        order = Order.objects.get(material__name='LED 스포트라이트')
        data = OrderSerializer(order).data

        self.assertEqual(list(data), [
            'order_id', 'qr_code', 'order_status', 'ordered_at', 'quantity',
            'order_price', 'material', 'seller', 'pickup', 'payment', 'has_review',
        ])
        self.assertEqual(data['material']['name'], 'LED 스포트라이트')
        self.assertEqual(data['material']['photo_url'], '/media/materials/seed-led.png')
        self.assertEqual(data['seller']['company_name'], '(주)그린전시')
        self.assertTrue(re.search(r'T14:00:00\+09:00$', data['pickup']['pickup_time']))
        self.assertEqual(data['payment']['payment_method'], 'CARD')
        self.assertTrue(data['has_review'])

    def test_review(self):
        data = ReviewSerializer(Review.objects.get()).data

        self.assertEqual(data['rating'], 5)
        self.assertEqual(data['material_name'], 'LED 스포트라이트')
        self.assertEqual(data['buyer_name'], '김*코')  # 개인은 가운데를 가린다
        self.assertEqual(data['seller']['company_name'], '(주)그린전시')

    def test_seller_profile(self):
        company = CompanyMember.objects.get(email='company@ecoex.com')
        self.assertEqual(seller_profile(company), {
            'company_id': company.company_id,
            'company_name': '(주)그린전시',
            'industry': '공간 · 인테리어 전시',
            'sales_count': 2,  # 수거 완료
            'rating_average': 5.0,
            'review_count': 1,
            'selling_count': 4,  # 팔린 팔레트, 마감된 의자 빼고
        })

    def test_no_review_rating_is_none(self):
        self.assertIsNone(seller_profile(make_company(email='new@example.com',
                                                      number='2222222222'))['rating_average'])

    def test_hide_name(self):
        self.assertEqual(
            [hide_name(n) for n in ['김민지', '이솔', '남궁민수', '김']],
            ['김*지', '이*', '남**수', '김'],
        )
