"""Vision AI 상태 등급 판정 모듈 (PRD: docs/prd/07_Vision AI 상태 등급.md, API 명세 #8, 8장 7)

자재를 등록할 때 serializers.py의 MaterialCreateSerializer.create가 호출한다.
- OpenAI Vision 모델(gpt-4o-mini)을 사용하여 사진을 분석하고 'A', 'B', 'C' 중 하나의 등급을 판정한다.
- OpenAI 키는 backend/.env의 OPENAI_API_KEY를 os.getenv로 읽는다. (코드에 절대 하드코딩하지 않는다)
- 무장애 원칙(Fault Tolerance): API 키 미설정, 네트워크 타임아웃, 모델 오류 발생 시 자재 등록을 중단하지 않고
  경고 로그만 남긴 뒤 None(등급 분석 전)을 반환한다.
- 테스트 편의: 파일명에 'grade_a', 'grade_b', 'grade_c' 키워드가 있으면 해당 등급을 즉시 반환한다.
"""

import base64
import logging
import mimetypes
import os

logger = logging.getLogger(__name__)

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

    # 1. 파일명 기반 테스트 헬퍼 (PRD 3-d: 단위 테스트 및 개발 편의)
    photo_name = getattr(photo, 'name', '') or ''
    photo_name_lower = photo_name.lower()
    if 'grade_a' in photo_name_lower:
        return 'A'
    if 'grade_b' in photo_name_lower:
        return 'B'
    if 'grade_c' in photo_name_lower:
        return 'C'

    # 2. OpenAI API 키 확인
    api_key = os.getenv('OPENAI_API_KEY', '').strip()
    if not api_key or api_key == 'your-openai-api-key-here':
        logger.info("OPENAI_API_KEY가 설정되지 않아 AI 상태 등급 판정을 건너뜁니다.")
        return None

    try:
        from openai import OpenAI

        # 3. 사진 파일 읽기 및 base64 인코딩
        # 이후 저장 로직에서 파일을 정상적으로 읽을 수 있도록 읽은 후 포인터를 0으로 원복한다.
        if hasattr(photo, 'seek'):
            photo.seek(0)
        image_bytes = photo.read()
        if hasattr(photo, 'seek'):
            photo.seek(0)

        if not image_bytes:
            return None

        # MIME 타입 결정
        content_type = getattr(photo, 'content_type', None)
        if not content_type:
            content_type, _ = mimetypes.guess_type(photo_name)
        mime_type = content_type or 'image/jpeg'

        base64_image = base64.b64encode(image_bytes).decode('utf-8')
        data_url = f"data:{mime_type};base64,{base64_image}"

        # 4. OpenAI Vision API 호출 (gpt-4o-mini)
        client = OpenAI(api_key=api_key, timeout=10.0)
        response = client.chat.completions.create(
            model="gpt-4o-mini",
            messages=[
                {"role": "system", "content": SYSTEM_PROMPT},
                {
                    "role": "user",
                    "content": [
                        {"type": "text", "text": USER_PROMPT},
                        {
                            "type": "image_url",
                            "image_url": {
                                "url": data_url,
                                "detail": "low",
                            },
                        },
                    ],
                },
            ],
            max_tokens=10,
            temperature=0.1,
        )

        # 5. 응답 파싱 및 검증
        content = response.choices[0].message.content or ''
        grade = content.strip().upper()
        if grade in ('A', 'B', 'C'):
            return grade

        logger.warning("Vision AI 예상 외의 등급 응답: %s", content)
        return None

    except Exception as e:
        # 무장애 원칙: 예외 발생 시 자재 등록이 실패하지 않도록 경고 로그만 남기고 None 반환
        logger.warning("Vision AI 등급 판정 실패 (무장애 원칙에 따라 None 처리): %s", e)
        return None
