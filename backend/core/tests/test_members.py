"""회원 API 테스트: health, #1 기업 가입, #2 개인 가입, #3 로그인, #4 토큰 재발급, #5 내 정보"""
from django.contrib.auth.hashers import check_password
from django.test import TestCase

from core.models import CompanyMember

from . import PASSWORD, client_for, make_company, make_individual

COMPANY = {
    'company_name': '(주)그린전시',
    'business_number': '1234567890',
    'manager_name': '김담당',
    'industry': '전시',
    'email': 'green@example.com',
    'password': PASSWORD,
}


class HealthTest(TestCase):
    def test_health(self):
        response = client_for().get('/api/v1/health/')
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json(), {'status': 'ok'})


class SignupTest(TestCase):
    def test_company_signup(self):
        response = client_for().post('/api/v1/auth/company/signup/', COMPANY)

        self.assertEqual(response.status_code, 201)
        body = response.json()
        self.assertEqual(body['company_name'], '(주)그린전시')
        self.assertNotIn('password', body)  # 비밀번호는 돌려주지 않는다
        member = CompanyMember.objects.get(pk=body['company_id'])
        self.assertTrue(check_password(PASSWORD, member.password_hash))  # 해시로 저장

    def test_signup_ignores_old_token(self):
        # 옛 토큰이 붙어 와도 회원가입은 된다
        response = client_for().post(
            '/api/v1/auth/company/signup/',
            COMPANY,
            HTTP_AUTHORIZATION='Bearer dummy-access-company-1',
        )

        self.assertEqual(response.status_code, 201)

    def test_business_number_must_be_10_digits(self):
        data = {**COMPANY, 'business_number': '123-45-67890'}
        response = client_for().post('/api/v1/auth/company/signup/', data)

        self.assertEqual(response.status_code, 400)
        self.assertIn('business_number', response.json())

    def test_same_email_twice(self):
        make_company(email='green@example.com', number='9999999999')
        response = client_for().post('/api/v1/auth/company/signup/', COMPANY)

        self.assertEqual(response.status_code, 400)
        self.assertIn('email', response.json())

    def test_individual_signup(self):
        data = {
            'name': '김에코', 'interest_region': '경기', 'interest_category': '가구',
            'email': 'eco@example.com', 'password': PASSWORD,
        }
        response = client_for().post('/api/v1/auth/individual/signup/', data)

        self.assertEqual(response.status_code, 201)
        self.assertEqual(response.json()['name'], '김에코')
        self.assertNotIn('password', response.json())

    def test_short_password(self):
        data = {'name': '김에코', 'email': 'eco@example.com', 'password': '1234'}
        response = client_for().post('/api/v1/auth/individual/signup/', data)

        self.assertEqual(response.status_code, 400)
        self.assertIn('password', response.json())


class LoginTest(TestCase):
    def setUp(self):
        self.company = make_company()

    def login(self, member_type, email, password=PASSWORD):
        data = {'member_type': member_type, 'email': email, 'password': password}
        return client_for().post('/api/v1/auth/login/', data)

    def test_login(self):
        response = self.login('company', 'green@example.com')

        self.assertEqual(response.status_code, 200)
        body = response.json()
        self.assertEqual(body['member_type'], 'company')
        self.assertEqual(body['member_id'], self.company.company_id)
        self.assertEqual(body['name'], '(주)그린전시')
        self.assertIn('access', body)
        self.assertIn('refresh', body)

    def test_login_ignores_old_token(self):
        # 앱에 남아 있던 옛(더미) 토큰이 헤더에 붙어 와도 비밀번호로 로그인된다
        response = client_for().post(
            '/api/v1/auth/login/',
            {'member_type': 'company', 'email': 'green@example.com', 'password': PASSWORD},
            HTTP_AUTHORIZATION='Bearer dummy-access-company-1',
        )

        self.assertEqual(response.status_code, 200)

    def test_wrong_password(self):
        response = self.login('company', 'green@example.com', 'wrong-password')

        self.assertEqual(response.status_code, 401)
        self.assertEqual(response.json(), {'detail': '이메일 또는 비밀번호가 올바르지 않습니다.'})

    def test_wrong_member_type(self):
        # 기업 회원 이메일로 개인 회원 로그인을 하면 실패
        response = self.login('individual', 'green@example.com')
        self.assertEqual(response.status_code, 401)

    def test_token_refresh(self):
        refresh = self.login('company', 'green@example.com').json()['refresh']
        response = client_for().post('/api/v1/auth/token/refresh/', {'refresh': refresh})

        self.assertEqual(response.status_code, 200)
        self.assertIn('access', response.json())


class MeTest(TestCase):
    def test_company_me(self):
        company = make_company()
        response = client_for(company).get('/api/v1/auth/me/')

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()['member_type'], 'company')
        self.assertEqual(response.json()['company_id'], company.company_id)

    def test_individual_me(self):
        individual = make_individual()
        response = client_for(individual).get('/api/v1/auth/me/')

        self.assertEqual(response.json()['member_type'], 'individual')
        self.assertEqual(response.json()['name'], '김에코')

    def test_no_token(self):
        response = client_for().get('/api/v1/auth/me/')
        self.assertEqual(response.status_code, 401)
