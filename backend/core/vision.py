"""Vision AI 상태 등급 판정 모듈 (PRD: docs/prd/07_Vision AI 상태 등급.md, API 명세 #8, 8장 7)

자재를 등록할 때 serializers.py의 MaterialCreateSerializer.create가 호출한다.
- Google Gemini(무료 구간) 모델로 사진을 보고 'A', 'B', 'C' 중 하나의 등급을 판정한다.
- 키는 backend/.env의 GEMINI_API_KEY, 모델은 GEMINI_MODEL(없으면 DEFAULT_MODEL)을 os.getenv로 읽는다.
  (코드에 키를 쓰지 않는다)
- 무장애 원칙: 키가 없거나, 10초 안에 답이 없거나, 오류가 나면 다시 시도하지 않고
  경고 로그만 남긴 뒤 None(등급 분석 전)을 돌려준다. 자재 등록은 그대로 성공한다.
"""

import logging
import mimetypes
import os

logger = logging.getLogger(__name__)

DEFAULT_MODEL = 'gemini-3.5-flash-lite'
TIMEOUT_MS = 10_000  # 10초 (google-genai는 밀리초 단위)

SYSTEM_PROMPT = """당신은 산업전시회 철거 자재 및 재활용 소품의 외관 상태를 판정하는 품질 검사관입니다.
제공된 사진을 보고 자재의 손상, 오염, 스크래치 상태를 분석하여 아래 기준에 따라 정확히 한 글자('A', 'B', 'C')로만 답하세요. 다른 설명이나 공백은 포함하지 마세요.

[등급 기준]
- A: 파손, 휨, 흠집, 변색이 거의 없는 최상급 상태 (즉시 재사용 가능)
- B: 경미한 스크래치나 표면 사용감이 있으나, 구조적 결함이 없는 양호한 상태
- C: 찍힘, 페인트 오염, 모서리 손상 등이 있으나 보수 또는 부품용으로 재활용 가능한 상태"""

USER_PROMPT = "이 전시 자재/소품의 외관 상태 등급은 무엇입니까? (A, B, C 중 1글자만 답변)"


def judge_grade(photo) -> str | None:
    """올린 사진 파일(photo)을 보고 'A', 'B', 'C' 중 하나를 돌려준다.

    오류가 발생하거나 판정하지 못하면 무장애 원칙에 따라 None을 반환한다.
    """
    if not photo:
        return None

    # 1. Gemini API 키 확인
    api_key = os.getenv('GEMINI_API_KEY', '').strip()
    if not api_key:
        logger.info("GEMINI_API_KEY가 설정되지 않아 AI 상태 등급 판정을 건너뜁니다.")
        return None

    try:
        from google import genai
        from google.genai import types

        # 2. 사진 읽기. 뒤에서 사진을 저장할 수 있게 읽은 뒤 처음 위치로 되돌린다.
        if hasattr(photo, 'seek'):
            photo.seek(0)
        image_bytes = photo.read()
        if hasattr(photo, 'seek'):
            photo.seek(0)

        if not image_bytes:
            return None

        mime_type = (
            getattr(photo, 'content_type', None)
            or mimetypes.guess_type(getattr(photo, 'name', '') or '')[0]
            or 'image/jpeg'
        )

        # 3. Gemini 호출: 글자 질문 + 사진 (10초 제한, 재시도 없음)
        client = genai.Client(
            api_key=api_key,
            http_options=types.HttpOptions(
                timeout=TIMEOUT_MS,
                retry_options=types.HttpRetryOptions(attempts=1),
            ),
        )
        response = client.models.generate_content(
            model=os.getenv('GEMINI_MODEL', '').strip() or DEFAULT_MODEL,
            contents=[
                USER_PROMPT,
                types.Part.from_bytes(data=image_bytes, mime_type=mime_type),
            ],
            config=types.GenerateContentConfig(
                system_instruction=SYSTEM_PROMPT,
                temperature=0.1,
            ),
        )

        # 4. 응답에서 A·B·C 한 글자만 받는다 ("A." 같은 마침표는 허용)
        content = response.text or ''
        grade = content.strip().rstrip('.').upper()
        if grade in ('A', 'B', 'C'):
            return grade

        logger.warning("Vision AI 예상 외의 등급 응답: %s", content)
        return None

    except Exception as e:
        # 무장애 원칙: 예외 발생 시 자재 등록이 실패하지 않도록 경고 로그만 남기고 None 반환
        logger.warning("Vision AI 등급 판정 실패 (무장애 원칙에 따라 None 처리): %s", e)
        return None
