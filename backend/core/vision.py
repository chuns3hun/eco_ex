"""Vision AI 상태 등급 판정 자리 (API 명세 #8, 8장 7)

자재를 등록할 때 serializers.py의 MaterialCreateSerializer.create가 부른다.
지금은 늘 None(등급 분석 전)이다. 강명진이 07 Vision AI PRD에서 채운다.
- OpenAI 키는 backend/.env의 OPENAI_API_KEY를 os.getenv로 읽는다. (코드에 쓰지 않는다)
- 판정에 실패하면 오류를 내지 말고 None을 돌려준다. 등록은 그대로 된다.
"""


def judge_grade(photo):
    """올린 사진 파일(photo)을 보고 'A', 'B', 'C' 중 하나를 돌려준다. 모르면 None."""
    return None
