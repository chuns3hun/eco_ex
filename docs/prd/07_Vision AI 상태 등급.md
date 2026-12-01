# PRD: Vision AI 상태 등급 판정 (서버 모듈)

- 작성자: 강명진 / 브랜치: feature/vision-grade
- 기준 문서: docs/구현가이드라인_1102.md, docs/API명세.md(#8, 8장 7), docs/prd/05_공통서버.md(3-d)
- 상태: 확정 (구현 전)

## 1. 목적
기업 회원이 전시 철거 자재 또는 소품을 등록할 때(`POST /api/v1/materials/`), 업로드한 사진을 서버에서 Gemini 모델을 통해 분석하여 외관 상태 등급(`A`, `B`, `C`)을 자동으로 판정하고 저장한다.
- 판매자가 직접 등급을 자의적으로 기재하는 번거로움과 왜곡을 방지하고, 객관적이고 일관된 품질 등급을 부여한다.
- **앱 화면은 없다**: 별도의 AI 판정 화면이나 엔드포인트 없이, 기존 자재 등록 API(#8) 내부에서 백엔드 함수 `judge_grade(photo)`가 사진을 분석해 DB `material.condition_grade`에 저장한다. (API 명세 8장 7)

## 2. 사용자
| 사용자 | 이 기능에서 겪는 것 |
|---|---|
| 기업 회원 (판매자) | 자재 등록 시 사진을 첨부하면, 등록 완료 응답에 AI가 판정한 등급(`condition_grade`)이 포함되어 돌아온다 |
| 구매자 (개인/기업) | 상품 상세 및 홈 화면에서 AI가 판정한 객관적인 등급(A/B/C)을 확인한다 |

## 3. 기능

### a. `judge_grade(photo)` 서버 판정 함수 (`backend/core/vision.py`)
- 자재 등록 뷰/시리얼라이저에서 전달받은 사진 파일(`photo`)을 바탕으로 Google Gemini API(무료 구간, 공식 패키지 `google-genai`)를 호출한다.
- API 키(`GEMINI_API_KEY`)는 `backend/.env`에서 읽어온다. 절대 소스코드에 하드코딩하지 않는다.
- 모델: `GEMINI_MODEL` 환경 변수, 비어 있으면 `gemini-3.5-flash-lite` (무료 구간).

### b. 등급 판정 프롬프트 및 기준
시스템 및 유저 프롬프트를 통해 산업전시회 철거 자재/소품의 특성을 고려하여 아래 3가지 등급 중 하나(`A`, `B`, `C`)만 정확히 1글자로 답하도록 지시한다.
- **A등급 (신품급)**: 파손, 휨, 흠집, 변색이 거의 없는 최상급 자재/소품. 즉시 재사용 가능.
- **B등급 (양호)**: 경미한 스크래치나 표면 사용감이 있으나, 구조적 결함이 없는 자재.
- **C등급 (사용감 있음)**: 찍힘, 페인트 오염, 모서리 손상 등이 있으나 보수 또는 부품용으로 재활용 가능한 자재.
- 응답 파싱: 모델 응답 문자열에서 공백을 제거하고 대문자로 변환하여 `A`, `B`, `C` 중 하나인지 검증한다.

### c. 장애 허용 및 예외 처리 (Fault Tolerance, API 명세 8장 7)
- Gemini API 호출 실패, 네트워크 타임아웃, API 키 미설정, 판독 불가 사진 등의 오류가 발생해도 **자재 등록 자체는 절대 실패하지 않는다**.
- 오류 발생 시 서버 로그에 경고를 남기고 `None`을 반환한다.
- DB에는 `condition_grade`가 `null`로 저장되며, 자재 등록 응답(201)에 `condition_grade: null`이 포함된다. (앱은 "등급 분석 전"으로 표시)

### d. 개발 및 테스트 환경 (더미 동작)
- `backend/.env`에 `GEMINI_API_KEY`가 없거나 단위 테스트 실행 시(`python manage.py test`)에는 Gemini API를 호출하지 않고 모의(Mock) 판정 또는 `None`을 안전하게 반환한다.
- 파일명에 `grade_a`, `grade_b`, `grade_c` 등의 키워드가 포함된 경우 해당 등급을 반환하도록 테스트 헬퍼를 지원할 수 있다.

## 4. 화면
**화면 없음 (서버 내부 처리 모듈)**.
- 별도의 모달, 바텀시트, 화면이 존재하지 않는다.
- 결과 표시는 기존 판매 등록 완료 화면(`docs/figma/sell_complete.png`)의 등급 배지(`SellTexts.gradeBadge`) 및 상품 상세 화면(`docs/figma/detail_2.png`)에서 확인한다.

## 5. 데이터 / API
별도의 신규 API는 없으며, 기존 자재 등록 API를 그대로 사용한다.

### 자재 등록 API (#8 `POST /api/v1/materials/`, 기업 회원)
- 요청 본문: Multipart FormData (사진 파일 `photo` 포함)
- 서버 처리 흐름:
  1. `POST /api/v1/materials/` 수신
  2. 업로드된 `photo` 파일로 `vision.judge_grade(photo)` 호출
  3. 판정된 등급(`'A'`, `'B'`, `'C'` 또는 실패 시 `None`)을 `material.condition_grade`에 저장
  4. 자재 응답 반환 (201 Created)
- 응답 JSON:
```json
{
  "material_id": 4,
  "name": "LED 스포트라이트",
  "category": "가전",
  "condition_grade": "A",
  "sale_type": "TIMESALE",
  "quantity": 12,
  "weight_kg": "6.00",
  "origin_price": 300000,
  "price": null,
  "current_price": 85000,
  "photo_url": "http://10.0.2.2:8000/media/materials/3f2a.jpg",
  "pickup_location": "KINTEX 제1전시장 4홀",
  "seller": { "company_id": 1, "company_name": "(주)그린전시" },
  "timesale": { ... }
}
```

## 6. 파일
| 파일 | 하는 일 |
|---|---|
| `backend/core/vision.py` | `judge_grade(photo)` 함수: Gemini API 호출, 프롬프트 전송, 등급('A'/'B'/'C') 반환 |
| `backend/core/views.py` (또는 `serializers.py`) | 자재 등록 로직에서 `judge_grade`를 호출하여 `condition_grade`에 채워 넣기 |
| `backend/core/tests.py` | `judge_grade` 단위 테스트 (Mocking을 통한 A/B/C 판정 및 실패 시 None 반환 검증) |
| `backend/.env.example` | `GEMINI_API_KEY=`, `GEMINI_MODEL=` 환경 변수 명시 |
| `backend/requirements.txt` | `google-genai` 패키지 명시 |

## 7. 규칙과 예외
- 교수님 가이드라인 및 CLAUDE.md 원칙 준수: 코드는 간단하고 직관적으로 작성하며 300줄을 넘지 않는다.
- Gemini API 키는 절대 커밋하지 않으며 `.env`에서 `os.environ` 또는 `django-environ`으로 읽어온다.
- AI 판정 실패로 인해 판매 자재 등록 트랜잭션이 중단되거나 500 에러를 유발해서는 안 된다.

## 8. 이번 범위에서 제외
- 판매자가 AI가 판정한 등급을 임의로 수정/편집하는 기능
- 여러 장 사진 다중 분석
- 클라이언트 단독 Vision API 호출

## 9. 완료 기준
- 사진 파일이 포함된 자재 등록 요청 시 `judge_grade(photo)`가 정상 호출된다.
- 정상적인 자재 사진에 대해 Gemini가 판정한 `'A'`, `'B'`, `'C'` 중 하나의 문자열이 `condition_grade` 컬럼에 저장된다.
- API 키가 없거나 호출 중 에러가 발생해도 자재 등록은 201로 성공하며 `condition_grade`는 `null`이 된다.
- `python manage.py test core`의 Vision AI 관련 단위 테스트가 모두 통과한다.

## 10. 정한 것
1. **서버 내부 함수로 구현**: 별도 API나 앱 화면 없이, `#8 POST /materials/` 내부에서 동작하는 `judge_grade(photo)` 함수로 정했다 (API 명세 8장 7).
2. **Gemini 키 분리**: `backend/.env` 파일에서 키를 관리하고 저장소에는 올리지 않는다.
3. **무장애 원칙**: AI 판정 실패 시 예외를 전파하지 않고 `None`을 반환해 자재 등록을 완수한다.

---

# 단계별 프롬프트

> 공통 5단계를 서버 모듈 작업에 맞게 적용. 단계마다 실행 → 소스 확인 → 테스트 → 로컬 커밋 후 다음 단계로 간다.

1. 설계: "docs/prd/07_Vision AI 상태 등급.md를 보고 backend/core/vision.py 함수 규격, Gemini 프롬프트, 실패 처리 정책을 정리해 줘. 코드는 아직 바꾸지 마."
2. 의존성 및 키 설정: "backend/requirements.txt에 google-genai 패키지를 추가하고, backend/.env.example에 GEMINI_API_KEY를 명시해 줘. settings.py에서 환경 변수를 읽도록 준비해 줘."
3. 판정 로직 구현: "backend/core/vision.py에 judge_grade(photo) 함수를 구현해 줘. Gemini API를 호출하여 A/B/C를 파싱하고, 오류 발생 시 None을 반환하도록 작성해 줘."
4. 자재 등록 연동: "자재 등록(#8) 뷰/시리얼라이저에 judge_grade를 연결하여 등록 시 condition_grade가 채워지도록 해 줘. Mock을 이용한 단위 테스트를 backend/core/tests.py에 작성해 줘."
5. 확인·통합: python manage.py test core 실행 및 실제 이미지 등록 테스트로 A/B/C 저장 확인 → PR로 main에 병합

## 동작 순서 (발표용)
판매 등록 화면에서 자재 사진 및 정보 입력 후 [등록하기] 클릭
→ 앱이 `POST /api/v1/materials/` 로 사진(multipart) 전송
→ 서버가 `judge_grade(photo)` 호출
→ Gemini 모델이 사진 분석 후 'A', 'B', 'C' 중 하나 판정 (오류 시 None)
→ `material.condition_grade`에 판정 결과 저장 후 201 JSON 응답 반환
→ 앱 화면(완료 화면 및 홈/상세 화면)에 AI가 매긴 등급 배지 표시
