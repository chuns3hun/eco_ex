"""후기·판매자 API 테스트: #16 후기 쓰기, #18 판매자 프로필, #19 판매자가 받은 후기"""
from django.test import TestCase

from core.models import Review

from . import client_for, make_company, make_individual, make_material, make_order, make_timesale


class ReviewCreateTest(TestCase):
    def setUp(self):
        self.seller = make_company()
        self.buyer = make_individual(name='김민지')
        self.order = make_order(make_material(self.seller), self.buyer, status='COMPLETED')
        self.url = f'/api/v1/orders/{self.order.pk}/review/'

    def write(self, member=None, **fields):
        data = {'rating': 5, 'content': '사진과 상태가 같아요.', **fields}
        return client_for(member or self.buyer).post(self.url, data, format='json')

    def test_write(self):
        response = self.write()

        self.assertEqual(response.status_code, 201)
        body = response.json()
        self.assertEqual(body['order_id'], self.order.pk)
        self.assertEqual(body['rating'], 5)
        self.assertEqual(body['material_name'], 'MDF 합판 패널')
        self.assertEqual(body['buyer_name'], '김*지')
        # 주문 응답의 has_review도 바뀐다
        order = client_for(self.buyer).get(f'/api/v1/orders/{self.order.pk}/').json()
        self.assertTrue(order['has_review'])

    def test_content_can_be_empty(self):
        response = self.write(content='')
        self.assertEqual(response.status_code, 201)

    def test_only_once(self):
        self.write()
        response = self.write()

        self.assertEqual(response.status_code, 400)
        self.assertEqual(response.json(), {'detail': '이미 후기를 쓴 주문입니다.'})
        self.assertEqual(Review.objects.count(), 1)

    def test_only_completed_order(self):
        self.order.order_status = 'PICKING_UP'
        self.order.save()
        response = self.write()

        self.assertEqual(response.json(), {'detail': '수거가 완료된 주문만 후기를 쓸 수 있습니다.'})

    def test_only_the_buyer(self):
        response = self.write(self.seller)

        self.assertEqual(response.status_code, 403)
        self.assertEqual(response.json(), {'detail': '내 주문에만 후기를 쓸 수 있습니다.'})

    def test_input_errors(self):
        self.assertEqual(self.write(rating=6).json(), {'rating': ['1에서 5 사이로 입력해 주세요.']})
        self.assertEqual(self.write(rating=0).json(), {'rating': ['1에서 5 사이로 입력해 주세요.']})
        self.assertEqual(self.write(content='가' * 501).json(),
                         {'content': ['500자 이하로 입력해 주세요.']})


class SellerTest(TestCase):
    def setUp(self):
        self.seller = make_company()
        material = make_material(self.seller)
        make_material(self.seller, name='팔린 자재', quantity=0)
        make_timesale(self.seller, name='마감된 자재', hours_ago=10, hours_left=-1)

        buyer = make_individual(name='김민지')
        company_buyer = make_company(email='buyer@example.com', name='(주)바이어',
                                     number='1111111111')
        old = make_order(material, buyer, 1, status='COMPLETED')
        new = make_order(material, company_buyer, 2, status='COMPLETED')
        make_order(material, buyer, 3, status='WAITING')
        Review.objects.create(order=old, rating=5, content='좋아요')
        Review.objects.create(order=new, rating=4)

    def test_profile(self):
        response = client_for().get(f'/api/v1/sellers/{self.seller.pk}/')

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json(), {
            'company_id': self.seller.pk,
            'company_name': '(주)그린전시',
            'industry': '전시',
            'sales_count': 2,  # 수거 완료만
            'rating_average': 4.5,
            'review_count': 2,
            'selling_count': 1,  # 팔린 자재, 마감된 자재 빼고
        })

    def test_reviews_newest_first(self):
        response = client_for().get(f'/api/v1/sellers/{self.seller.pk}/reviews/')

        self.assertEqual(response.status_code, 200)
        self.assertEqual(
            [(r['rating'], r['buyer_name']) for r in response.json()],
            [(4, '(주)바이어'), (5, '김*지')],  # 기업은 상호명 그대로
        )

    def test_not_found(self):
        for url in ['/api/v1/sellers/999/', '/api/v1/sellers/999/reviews/']:
            response = client_for().get(url)
            self.assertEqual(response.status_code, 404)
            self.assertEqual(response.json(), {'detail': '판매자를 찾을 수 없습니다.'})
