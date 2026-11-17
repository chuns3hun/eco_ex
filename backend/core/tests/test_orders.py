"""주문 API 테스트: #11 주문·결제, #12 내 주문, #13 주문 상세, #14 QR 확인, #15 수거 완료"""
from unittest.mock import patch

from django.test import TestCase

from core.models import Order, Payment

from . import (
    client_for, make_company, make_individual, make_material, make_order, make_slot,
    make_timesale,
)


class OrderCreateTest(TestCase):
    def setUp(self):
        self.seller = make_company()
        self.buyer = make_individual()
        self.material = make_material(self.seller, quantity=10, price=10000)
        self.slot = make_slot(self.material, 24)

    def order(self, member=None, **fields):
        data = {
            'material_id': self.material.pk, 'pickup_id': self.slot.pk,
            'quantity': 3, 'payment_method': 'CARD', **fields,
        }
        return client_for(member or self.buyer).post('/api/v1/orders/', data, format='json')

    def assert_error(self, response, body):
        self.assertEqual(response.status_code, 400)
        self.assertEqual(response.json(), body)

    def test_order(self):
        response = self.order()

        self.assertEqual(response.status_code, 201)
        body = response.json()
        self.assertEqual(body['order_status'], 'WAITING')
        self.assertEqual(body['order_price'], 30000)  # 1개 가격 × 수량
        self.assertEqual(body['payment']['payment_amount'], 30000)  # 수수료 없음
        self.assertEqual(body['pickup']['pickup_id'], self.slot.pk)
        self.assertFalse(body['has_review'])
        self.assertRegex(body['qr_code'], rf'^EX-\d{{6}}-{body["order_id"]:04d}$')
        self.material.refresh_from_db()
        self.assertEqual(self.material.quantity, 7)  # 10 − 3

        # 주문한 슬롯은 예약됨
        slots = client_for().get(f'/api/v1/materials/{self.material.pk}/pickup-slots/').json()
        self.assertTrue(slots[0]['is_reserved'])

    def test_timesale_price_now(self):
        self.material = make_timesale(self.seller, hours_ago=3)  # 지금 220,000원
        self.slot = make_slot(self.material, 24)

        response = self.order(quantity=2, payment_method='BANK_TRANSFER')

        self.assertEqual(response.json()['order_price'], 440000)
        self.assertEqual(response.json()['payment']['payment_method'], 'BANK_TRANSFER')

    def test_company_can_buy_but_not_own_material(self):
        other = make_company(email='other@example.com', number='1111111111')
        self.assertEqual(self.order(other).status_code, 201)

        response = self.order(self.seller, pickup_id=make_slot(self.material, 25).pk)
        self.assert_error(response, {'detail': '내가 등록한 자재는 주문할 수 없습니다.'})

    def test_need_login(self):
        response = client_for().post('/api/v1/orders/', {}, format='json')
        self.assertEqual(response.status_code, 401)

    def test_slot_errors(self):
        reserved = make_order(self.material, make_individual('x@example.com', '이솔'), 30).pickup
        self.assert_error(self.order(pickup_id=reserved.pk),
                          {'pickup_id': ['이미 예약된 수거 시간입니다.']})

        other_material = make_material(self.seller, name='다른 자재')
        other_slot = make_slot(other_material, 24)
        self.assert_error(self.order(pickup_id=other_slot.pk),
                          {'pickup_id': ['이 자재의 수거 시간이 아닙니다.']})

        past = make_slot(self.material, -1)
        self.assert_error(self.order(pickup_id=past.pk), {'pickup_id': ['지난 수거 시간입니다.']})

    def test_quantity_errors(self):
        self.assert_error(self.order(quantity=11),
                          {'quantity': ['남은 수량보다 많이 주문할 수 없습니다.']})
        self.assert_error(self.order(quantity=0), {'quantity': ['1개 이상이어야 합니다.']})

    def test_material_errors(self):
        self.assertEqual(self.order(material_id=999).json(), {'detail': '자재를 찾을 수 없습니다.'})

        self.material.quantity = 0
        self.material.save()
        self.assert_error(self.order(), {'detail': '판매가 끝난 자재입니다.'})

        ended = make_timesale(self.seller, hours_ago=10, hours_left=-1)
        response = self.order(material_id=ended.pk, pickup_id=make_slot(ended, 24).pk)
        self.assert_error(response, {'detail': '마감된 타임세일입니다.'})

    def test_payment_method(self):
        response = self.order(payment_method='CASH')
        self.assertEqual(response.status_code, 400)
        self.assertIn('payment_method', response.json())

    def test_all_or_nothing(self):
        # 결제 저장이 실패하면 주문도, 수량 줄이기도 취소된다
        with patch.object(Payment.objects, 'create', side_effect=RuntimeError):
            with self.assertRaises(RuntimeError):
                self.order()

        self.assertEqual(Order.objects.count(), 0)
        self.material.refresh_from_db()
        self.assertEqual(self.material.quantity, 10)

    def test_same_slot_at_the_same_time(self):
        # 검사를 통과한 뒤 다른 사람이 먼저 같은 슬롯을 주문한 경우 → DB 유일 조건이 막는다
        make_order(self.material, make_individual('x@example.com', '이솔'), 30)
        taken = Order.objects.get().pickup
        with patch('core.order_serializers.OrderCreateSerializer.check', return_value=10000):
            response = self.order(pickup_id=taken.pk)

        self.assert_error(response, {'pickup_id': ['이미 예약된 수거 시간입니다.']})


class OrderReadTest(TestCase):
    def setUp(self):
        self.seller = make_company()
        self.buyer = make_individual()
        material = make_material(self.seller)
        self.first = make_order(material, self.buyer, 24)
        self.second = make_order(material, self.buyer, 25)
        make_order(material, make_individual('x@example.com', '이솔'), 26)

    def test_my_orders_newest_first(self):
        response = client_for(self.buyer).get('/api/v1/orders/')

        self.assertEqual(response.status_code, 200)
        ids = [o['order_id'] for o in response.json()]
        self.assertEqual(ids, [self.second.pk, self.first.pk])  # 남의 주문은 없음

    def test_company_bought_orders(self):
        # 기업 회원의 #12는 "산" 주문만. 판 주문은 나오지 않는다
        self.assertEqual(client_for(self.seller).get('/api/v1/orders/').json(), [])

    def test_detail_buyer_and_seller(self):
        url = f'/api/v1/orders/{self.first.pk}/'
        self.assertEqual(client_for(self.buyer).get(url).json()['order_id'], self.first.pk)
        self.assertEqual(client_for(self.seller).get(url).status_code, 200)

        stranger = make_individual('s@example.com', '남궁민수')
        response = client_for(stranger).get(url)
        self.assertEqual(response.status_code, 403)
        self.assertEqual(response.json(), {'detail': '내 주문만 볼 수 있습니다.'})

    def test_detail_not_found(self):
        response = client_for(self.buyer).get('/api/v1/orders/999/')
        self.assertEqual(response.status_code, 404)
        self.assertEqual(response.json(), {'detail': '주문을 찾을 수 없습니다.'})


class OrderStatusTest(TestCase):
    """상태는 대기 → 수거 중(#14, 판매자) → 수거 완료(#15, 구매자) 순서로만"""

    def setUp(self):
        self.seller = make_company()
        self.buyer = make_individual()
        self.order = make_order(make_material(self.seller), self.buyer)
        self.complete_url = f'/api/v1/orders/{self.order.pk}/complete/'

    def scan(self, member, qr_code=None):
        data = {'qr_code': qr_code or self.order.qr_code}
        return client_for(member).post('/api/v1/orders/scan/', data, format='json')

    def test_waiting_to_picking_up_to_completed(self):
        response = self.scan(self.seller)
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()['order_status'], 'PICKING_UP')

        response = client_for(self.buyer).post(self.complete_url)
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()['order_status'], 'COMPLETED')

    def test_cannot_skip_or_repeat(self):
        response = client_for(self.buyer).post(self.complete_url)  # 대기 → 완료 건너뛰기
        self.assertEqual(response.status_code, 400)
        self.assertEqual(response.json(), {'detail': '수거 중인 주문만 완료할 수 있습니다.'})

        self.scan(self.seller)
        response = self.scan(self.seller)  # 두 번 찍기
        self.assertEqual(response.json(), {'detail': '대기 중인 주문만 수거를 시작할 수 있습니다.'})

    def test_scan_only_the_seller(self):
        other = make_company(email='other@example.com', number='1111111111')
        response = self.scan(other)
        self.assertEqual(response.status_code, 403)
        self.assertEqual(response.json(),
                         {'detail': '내가 판매한 자재의 주문만 확인할 수 있습니다.'})
        self.assertEqual(self.scan(self.buyer).status_code, 403)  # 구매자도 안 됨

    def test_scan_unknown_qr(self):
        self.assertEqual(self.scan(self.seller, 'EX-000000-9999').status_code, 404)
        response = client_for(self.seller).post('/api/v1/orders/scan/', {}, format='json')
        self.assertEqual(response.json(), {'qr_code': ['QR 번호를 보내 주세요.']})

    def test_complete_only_the_buyer(self):
        self.scan(self.seller)
        response = client_for(self.seller).post(self.complete_url)
        self.assertEqual(response.status_code, 403)
        self.assertEqual(response.json(), {'detail': '내 주문만 완료할 수 있습니다.'})
