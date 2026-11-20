"""자재 API 테스트: #6 목록, #7 상세, #8 등록, #9 수거 슬롯 조회, #10 수거 슬롯 등록"""
import shutil
from datetime import timedelta
from unittest.mock import patch

from django.conf import settings
from django.test import TestCase, override_settings
from django.utils import timezone

from core.models import Material, Order

from . import (
    client_for, make_company, make_individual, make_material, make_slot, make_timesale,
    photo_file,
)


class MaterialListTest(TestCase):
    def setUp(self):
        self.seller = make_company()

    def names(self, query=''):
        response = client_for().get(f'/api/v1/materials/{query}')
        self.assertEqual(response.status_code, 200)
        return [m['name'] for m in response.json()]

    def test_newest_first_and_hide_sold_or_ended(self):
        make_material(self.seller, name='합판')
        make_material(self.seller, name='팔린 팔레트', quantity=0)
        make_timesale(self.seller, name='마감된 의자', hours_ago=10, hours_left=-1)
        make_timesale(self.seller, name='냉장고')

        self.assertEqual(self.names(), ['냉장고', '합판'])

    def test_filters(self):
        make_material(self.seller, name='합판', category='목재')
        make_material(self.seller, name='트러스', category='금속')
        make_timesale(self.seller, name='냉장고')

        self.assertEqual(self.names('?category=금속'), ['트러스'])
        self.assertEqual(self.names('?sale_type=TIMESALE'), ['냉장고'])

    def test_search_name(self):
        make_material(self.seller, name='알루미늄 트러스')
        make_material(self.seller, name='MDF 합판')

        self.assertEqual(self.names('?q=트러스'), ['알루미늄 트러스'])
        self.assertEqual(self.names('?q=mdf'), ['MDF 합판'])  # 대소문자 상관없이

    def test_seller(self):
        other = make_company(email='other@example.com', number='1111111111')
        make_material(self.seller, name='합판')
        make_material(other, name='트러스')

        self.assertEqual(self.names(f'?seller={other.company_id}'), ['트러스'])
        self.assertEqual(self.names('?seller=abc'), [])  # 숫자가 아니면 빈 목록

    def test_sort_deadline(self):
        make_material(self.seller, name='합판')  # 정가는 맨 뒤
        make_timesale(self.seller, name='의자', hours_left=2)
        make_timesale(self.seller, name='냉장고', hours_left=5)

        self.assertEqual(self.names(), ['냉장고', '의자', '합판'])  # 기본: 최근 등록 순
        self.assertEqual(self.names('?sort=deadline'), ['의자', '냉장고', '합판'])

    def test_timesale_current_price(self):
        make_timesale(self.seller, hours_ago=3)  # 250,000 − 3시간 × 10,000
        item = client_for().get('/api/v1/materials/').json()[0]

        self.assertIsNone(item['price'])
        self.assertEqual(item['current_price'], 220000)
        self.assertEqual(item['timesale']['min_price'], 100000)
        self.assertFalse(item['timesale']['is_ended'])
        self.assertEqual(item['seller'], {'company_id': self.seller.company_id,
                                          'company_name': '(주)그린전시'})


class MaterialDetailTest(TestCase):
    def test_detail_with_upcoming_slots(self):
        material = make_material(make_company())
        make_slot(material, -2)  # 지난 슬롯은 안 나온다
        later = make_slot(material, 5)
        sooner = make_slot(material, 2)

        response = client_for().get(f'/api/v1/materials/{material.pk}/')

        self.assertEqual(response.status_code, 200)
        slots = response.json()['pickup_slots']
        self.assertEqual([s['pickup_id'] for s in slots], [sooner.pk, later.pk])

    def test_sold_out_material_is_still_shown(self):
        material = make_material(make_company(), quantity=0)
        response = client_for().get(f'/api/v1/materials/{material.pk}/')
        self.assertEqual(response.status_code, 200)

    def test_not_found(self):
        response = client_for().get('/api/v1/materials/999/')

        self.assertEqual(response.status_code, 404)
        self.assertEqual(response.json(), {'detail': '자재를 찾을 수 없습니다.'})


class MaterialCreateTest(TestCase):
    @classmethod
    def tearDownClass(cls):
        shutil.rmtree(settings.MEDIA_ROOT, ignore_errors=True)  # 테스트로 올린 사진 지우기
        super().tearDownClass()

    def setUp(self):
        self.seller = make_company()

    def post(self, member, **fields):
        data = {
            'name': '알루미늄 트러스', 'category': '금속', 'sale_type': 'FIXED',
            'quantity': 12, 'weight_kg': '120.5', 'origin_price': 800000,
            'price': 726000, 'pickup_location': 'COEX A홀', 'photo': photo_file(),
            **fields,
        }
        return client_for(member).post('/api/v1/materials/', data, format='multipart')

    def test_fixed_material(self):
        response = self.post(self.seller)

        self.assertEqual(response.status_code, 201)
        body = response.json()
        self.assertEqual(body['current_price'], 726000)
        self.assertEqual(body['weight_kg'], '120.50')
        self.assertIsNone(body['condition_grade'])
        self.assertIsNone(body['timesale'])
        self.assertTrue(body['photo_url'].startswith('http://testserver/media/materials/'))
        self.assertEqual(body['seller']['company_id'], self.seller.company_id)

    @override_settings(DEBUG=False)
    def test_photo_is_served_when_debug_false(self):
        # 배포 서버(DEBUG=False)에서도 올린 사진 주소가 열린다
        photo_url = self.post(self.seller).json()['photo_url']
        path = photo_url.removeprefix('http://testserver')

        response = self.client.get(path)

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response['Content-Type'], 'image/jpeg')

    def test_vision_grade(self):
        # Vision AI(judge_grade)가 등급을 돌려주면 그대로 저장한다
        with patch('core.serializers.judge_grade', return_value='B') as judge:
            response = self.post(self.seller)

        judge.assert_called_once()
        self.assertEqual(response.json()['condition_grade'], 'B')

    def test_timesale_material(self):
        now = timezone.now()
        response = self.post(
            self.seller, sale_type='TIMESALE', price='', start_price=160000,
            min_price=100000, drop_per_hour=10000,
            start_at=now.isoformat(), deadline=(now + timedelta(days=1)).isoformat(),
        )

        self.assertEqual(response.status_code, 201)
        self.assertIsNone(response.json()['price'])
        self.assertEqual(response.json()['timesale']['start_price'], 160000)

    def test_only_company_member(self):
        self.assertEqual(self.post(None).status_code, 401)
        response = self.post(make_individual())

        self.assertEqual(response.status_code, 403)
        self.assertEqual(response.json(), {'detail': '기업 회원만 자재를 등록할 수 있습니다.'})

    def test_fixed_needs_price(self):
        response = self.post(self.seller, price='')

        self.assertEqual(response.status_code, 400)
        self.assertEqual(response.json(), {'price': ['정가 자재는 판매 가격이 필수입니다.']})

    def test_timesale_checks(self):
        missing = self.post(self.seller, sale_type='TIMESALE')
        self.assertEqual(missing.status_code, 400)
        self.assertIn('start_price', missing.json())

        now = timezone.now()
        wrong = self.post(
            self.seller, sale_type='TIMESALE', start_price=100000, min_price=200000,
            drop_per_hour=1000, start_at=now.isoformat(),
            deadline=(now - timedelta(hours=1)).isoformat(),
        )
        self.assertEqual(wrong.status_code, 400)
        self.assertEqual(set(wrong.json()), {'min_price', 'deadline'})

    def test_photo_extension(self):
        response = self.post(self.seller, photo=photo_file('photo.gif'))

        self.assertEqual(response.status_code, 400)
        self.assertIn('photo', response.json())
        self.assertEqual(Material.objects.count(), 0)


class PickupSlotTest(TestCase):
    def setUp(self):
        self.seller = make_company()
        self.material = make_material(self.seller)
        self.url = f'/api/v1/materials/{self.material.pk}/pickup-slots/'

    def test_list_upcoming_with_reserved(self):
        make_slot(self.material, -1)
        reserved = make_slot(self.material, 2)
        free = make_slot(self.material, 3)
        Order.objects.create(
            material=self.material, pickup=reserved, buyer_individual=make_individual(),
            quantity=1, order_price=10000,
        )

        response = client_for().get(self.url)

        self.assertEqual(response.status_code, 200)
        self.assertEqual(
            [(s['pickup_id'], s['is_reserved']) for s in response.json()],
            [(reserved.pk, True), (free.pk, False)],
        )

    def test_create_sorted(self):
        now = timezone.now()
        times = [(now + timedelta(hours=h)).isoformat() for h in (5, 2)]
        response = client_for(self.seller).post(self.url, {'pickup_times': times}, format='json')

        self.assertEqual(response.status_code, 201)
        body = response.json()
        self.assertEqual(len(body), 2)
        self.assertLess(body[0]['pickup_time'], body[1]['pickup_time'])
        self.assertFalse(body[0]['is_reserved'])

    def test_only_the_seller(self):
        other = make_company(email='other@example.com', number='1111111111')
        time = (timezone.now() + timedelta(hours=2)).isoformat()
        response = client_for(other).post(self.url, {'pickup_times': [time]}, format='json')

        self.assertEqual(response.status_code, 403)

    def test_past_and_duplicate_times(self):
        past = (timezone.now() - timedelta(hours=1)).isoformat()
        response = client_for(self.seller).post(self.url, {'pickup_times': [past]}, format='json')
        self.assertEqual(response.status_code, 400)
        self.assertIn('지난 시간', response.json()['pickup_times'][0])

        slot = make_slot(self.material, 4)
        same = {'pickup_times': [slot.pickup_time.isoformat()]}
        response = client_for(self.seller).post(self.url, same, format='json')
        self.assertEqual(response.status_code, 400)
        self.assertIn('이미 등록된', response.json()['pickup_times'][0])

    def test_not_found(self):
        response = client_for().get('/api/v1/materials/999/pickup-slots/')
        self.assertEqual(response.status_code, 404)
