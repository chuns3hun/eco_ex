"""Vision AI 상태 등급 판정 모듈 단위 테스트 (PRD: docs/prd/07_Vision AI 상태 등급.md)"""
from unittest.mock import MagicMock, patch

from django.core.files.uploadedfile import SimpleUploadedFile
from django.test import TestCase

from core.models import Material
from core.vision import judge_grade
from . import client_for, make_company, photo_file


class VisionJudgeGradeUnitTest(TestCase):
    """vision.py의 judge_grade 함수 단위 테스트. 실제 Gemini는 부르지 않고 가짜(mock)로 바꾼다."""

    def photo(self):
        return SimpleUploadedFile("shelf.jpg", b"dummy_image_bytes", content_type="image/jpeg")

    def test_none_if_no_api_key(self):
        """키 없음이면 None (Gemini를 부르지도 않는다)"""
        with patch('google.genai.Client') as mock_client_cls:
            with patch.dict('os.environ', {'GEMINI_API_KEY': ''}):
                self.assertIsNone(judge_grade(self.photo()))
        mock_client_cls.assert_not_called()

    def test_none_if_empty_photo(self):
        """사진이 없거나 빈 파일이면 None"""
        self.assertIsNone(judge_grade(None))

        empty_photo = SimpleUploadedFile("empty.jpg", b"", content_type="image/jpeg")
        with patch.dict('os.environ', {'GEMINI_API_KEY': 'test-key'}):
            self.assertIsNone(judge_grade(empty_photo))

    @patch('google.genai.Client')
    def test_grade_a(self, mock_client_cls):
        """A를 받으면 A (앞뒤 공백·줄바꿈은 무시)"""
        mock_client_cls.return_value.models.generate_content.return_value = MagicMock(text=' A \n')

        with patch.dict('os.environ', {'GEMINI_API_KEY': 'test-key'}):
            self.assertEqual(judge_grade(self.photo()), 'A')

        # 10초만 기다리고 다시 시도하지 않는다
        http_options = mock_client_cls.call_args.kwargs['http_options']
        self.assertEqual(http_options.timeout, 10_000)
        self.assertEqual(http_options.retry_options.attempts, 1)

    @patch('google.genai.Client')
    def test_invalid_answer_returns_none(self, mock_client_cls):
        """A·B·C가 아닌 이상한 답이면 None"""
        mock_client_cls.return_value.models.generate_content.return_value = MagicMock(
            text="이 자재는 D등급에 해당합니다."
        )

        with patch.dict('os.environ', {'GEMINI_API_KEY': 'test-key'}):
            self.assertIsNone(judge_grade(self.photo()))

    @patch('google.genai.Client')
    def test_error_returns_none(self, mock_client_cls):
        """무장애 원칙: 시간 초과·네트워크 오류가 나도 예외 없이 None"""
        mock_client_cls.return_value.models.generate_content.side_effect = Exception("timeout")

        with patch.dict('os.environ', {'GEMINI_API_KEY': 'test-key'}):
            self.assertIsNone(judge_grade(self.photo()))


class VisionMaterialRegistrationIntegrationTest(TestCase):
    """자재 등록 API(#8 POST /api/v1/materials/)와 Vision AI 연동 테스트"""

    def setUp(self):
        self.seller = make_company()

    def post_material(self, photo, **kwargs):
        data = {
            'name': '테스트 합판',
            'category': '목재',
            'sale_type': 'FIXED',
            'quantity': 10,
            'weight_kg': '50.0',
            'origin_price': 200000,
            'price': 150000,
            'pickup_location': 'KINTEX 1전시장',
            'photo': photo,
            **kwargs,
        }
        return client_for(self.seller).post('/api/v1/materials/', data, format='multipart')

    def test_registration_with_ai_grade_success(self):
        """Vision AI가 판정한 등급(A)이 응답과 DB condition_grade에 바르게 저장된다."""
        with patch('core.serializers.judge_grade', return_value='A') as mock_judge:
            response = self.post_material(photo_file())

        self.assertEqual(response.status_code, 201)
        body = response.json()
        self.assertEqual(body['condition_grade'], 'A')

        material = Material.objects.get(material_id=body['material_id'])
        self.assertEqual(material.condition_grade, 'A')
        mock_judge.assert_called_once()

    def test_registration_when_ai_grade_fails_or_none(self):
        """Vision AI 판정이 None이거나 실패해도 자재 등록은 201로 성공하며 condition_grade는 null이 된다."""
        with patch('core.serializers.judge_grade', return_value=None):
            response = self.post_material(photo_file())

        self.assertEqual(response.status_code, 201)
        body = response.json()
        self.assertIsNone(body['condition_grade'])

        material = Material.objects.get(material_id=body['material_id'])
        self.assertIsNone(material.condition_grade)
