"""Vision AI 상태 등급 판정 모듈 단위 테스트 (PRD: docs/prd/07_Vision AI 상태 등급.md)"""
from unittest.mock import MagicMock, patch

from django.core.files.uploadedfile import SimpleUploadedFile
from django.test import TestCase

from core.models import Material
from core.vision import judge_grade
from . import client_for, make_company, photo_file


class VisionJudgeGradeUnitTest(TestCase):
    """vision.py의 judge_grade 함수 단위 테스트"""

    def test_grade_by_filename_helper(self):
        """테스트 헬퍼: 파일명에 grade_a, grade_b, grade_c가 있으면 해당 등급을 즉시 반환한다."""
        photo_a = SimpleUploadedFile("sample_grade_a.jpg", b"image_data", content_type="image/jpeg")
        photo_b = SimpleUploadedFile("sample_grade_b.png", b"image_data", content_type="image/png")
        photo_c = SimpleUploadedFile("sample_grade_c.webp", b"image_data", content_type="image/webp")

        self.assertEqual(judge_grade(photo_a), 'A')
        self.assertEqual(judge_grade(photo_b), 'B')
        self.assertEqual(judge_grade(photo_c), 'C')

    def test_none_if_no_api_key(self):
        """API 키가 설정되지 않았거나 기본 예시 값인 경우 None을 반환한다."""
        photo = SimpleUploadedFile("normal.jpg", b"image_data", content_type="image/jpeg")

        with patch.dict('os.environ', {'OPENAI_API_KEY': ''}):
            self.assertIsNone(judge_grade(photo))

        with patch.dict('os.environ', {'OPENAI_API_KEY': 'your-openai-api-key-here'}):
            self.assertIsNone(judge_grade(photo))

    def test_none_if_empty_photo(self):
        """사진이 없거나 빈 파일인 경우 None을 반환한다."""
        self.assertIsNone(judge_grade(None))

        empty_photo = SimpleUploadedFile("empty.jpg", b"", content_type="image/jpeg")
        with patch.dict('os.environ', {'OPENAI_API_KEY': 'test-key'}):
            self.assertIsNone(judge_grade(empty_photo))

    @patch('openai.OpenAI')
    def test_successful_grade_parsing(self, mock_openai_cls):
        """OpenAI Vision API 호출 성공 시 'A', 'B', 'C' 문자열을 바르게 파싱하여 반환한다."""
        mock_client = MagicMock()
        mock_openai_cls.return_value = mock_client

        photo = SimpleUploadedFile("shelf.jpg", b"dummy_image_bytes", content_type="image/jpeg")

        for expected_grade in ['A', 'B', 'C']:
            mock_choice = MagicMock()
            mock_choice.message.content = f" {expected_grade} \n"
            mock_client.chat.completions.create.return_value = MagicMock(choices=[mock_choice])

            with patch.dict('os.environ', {'OPENAI_API_KEY': 'sk-test-key-1234'}):
                self.assertEqual(judge_grade(photo), expected_grade)

    @patch('openai.OpenAI')
    def test_invalid_model_response_returns_none(self, mock_openai_cls):
        """OpenAI 응답이 A/B/C가 아닌 예기치 않은 텍스트일 경우 None을 반환한다."""
        mock_client = MagicMock()
        mock_openai_cls.return_value = mock_client

        mock_choice = MagicMock()
        mock_choice.message.content = "이 자재는 D등급에 해당합니다."
        mock_client.chat.completions.create.return_value = MagicMock(choices=[mock_choice])

        photo = SimpleUploadedFile("chair.jpg", b"dummy_image_bytes", content_type="image/jpeg")
        with patch.dict('os.environ', {'OPENAI_API_KEY': 'sk-test-key-1234'}):
            self.assertIsNone(judge_grade(photo))

    @patch('openai.OpenAI')
    def test_fault_tolerance_on_api_exception(self, mock_openai_cls):
        """무장애 원칙: API 호출 중 네트워크 오류나 예외가 발생해도 예외를 전파하지 않고 None을 반환한다."""
        mock_client = MagicMock()
        mock_openai_cls.return_value = mock_client
        mock_client.chat.completions.create.side_effect = Exception("OpenAI Connection Timeout")

        photo = SimpleUploadedFile("panel.jpg", b"dummy_image_bytes", content_type="image/jpeg")
        with patch.dict('os.environ', {'OPENAI_API_KEY': 'sk-test-key-1234'}):
            # 예외가 발생하지 않고 안전하게 None 반환
            grade = judge_grade(photo)
            self.assertIsNone(grade)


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

    def test_registration_with_filename_helper_grade(self):
        """실제 judge_grade를 거쳐 파일명에 grade_b가 있으면 B등급으로 저장된다."""
        photo_b = SimpleUploadedFile("material_grade_b.jpg", b"dummy_content", content_type="image/jpeg")
        response = self.post_material(photo_b)

        self.assertEqual(response.status_code, 201)
        body = response.json()
        self.assertEqual(body['condition_grade'], 'B')
