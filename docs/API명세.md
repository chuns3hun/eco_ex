# 에코엑스 API 명세

- 작성: 천세훈 / 브랜치: feature/api-spec / 2026-11-15
- 기준
  - DB: 최종 ERD 8개 테이블 (archive/v1 `backend/core/models.py`)
  - 이미 있는 API: archive/v1 서버 코드 그대로 (`urls.py`, `views.py`, `serializers.py`)
  - 이미 만든 앱(로그인, 회원가입, 판매 등록, 앱 홈)이 쓰는 모양과 같다.
  - 새 API: 프로그램 목록(`docs/프로그램목록.md`: 상품 상세, 수거 지도, 주문·결제, QR 수거증, 주문 상태, 마이페이지, 후기·판매자 프로필, 자재 검색, Vision AI 상태 등급)과 Figma(`docs/figma/*.png`) 기준
- 이 문서는 명세만 적는다. 애매했던 것은 맨 뒤 8장에 모아 모두 정했다. (본문의 `(8장 N)`, 2026-11-15 확정 17개)
  - Vision AI 판정 방법(8장 7)만 강명진과 확인 예정

---

## 0. 한눈에 보기

주소는 모두 `/api/v1` 뒤에 붙는다. (예: `/auth/login/` → `http://10.0.2.2:8000/api/v1/auth/login/`)

| # | 방식 | 주소 | 설명 | 누가 | 쓰는 프로그램 | 상태 |
|---|---|---|---|---|---|---|
| 1 | POST | `/auth/individual/signup/` | 개인 회원가입 | 누구나 | 회원가입 | **있음** |
| 2 | POST | `/auth/company/signup/` | 기업 회원가입 | 누구나 | 회원가입 | **있음** |
| 3 | POST | `/auth/login/` | 로그인 (토큰 발급) | 누구나 | 로그인 | **있음** |
| 4 | POST | `/auth/token/refresh/` | access 토큰 다시 받기 | 누구나 (refresh 토큰) | 공통 | **있음** |
| 5 | GET | `/auth/me/` | 내 정보 | 로그인 | 마이페이지 | **있음** |
| 6 | GET | `/materials/` | 판매 중인 자재 목록 (+검색) | 누구나 | 앱 홈, 자재 검색, 수거 지도 | **있음** (검색 조건은 새로) |
| 7 | GET | `/materials/{material_id}/` | 자재 상세 (+수거 슬롯) | 누구나 | 상품 상세, 주문·결제 | **있음** |
| 8 | POST | `/materials/` | 자재 등록 (사진 포함) + Vision AI 상태 등급 판정 | 기업 회원 | 판매 등록, Vision AI 상태 등급 | **있음** (등급 판정은 새로) |
| 9 | GET | `/materials/{material_id}/pickup-slots/` | 수거 슬롯 목록 | 누구나 | 상품 상세, 주문·결제 | **있음** |
| 10 | POST | `/materials/{material_id}/pickup-slots/` | 수거 슬롯 등록 | 판매자 본인 | 판매 등록 | **있음** |
| 11 | POST | `/orders/` | 주문·결제 (수거 슬롯 예약) | 로그인 | 주문·결제 | **새로** |
| 12 | GET | `/orders/` | 내 주문 목록 | 로그인 | 마이페이지 | **새로** |
| 13 | GET | `/orders/{order_id}/` | 주문 상세 (결제·수거·QR) | 주문자 본인, 그 자재 판매자 | 주문·결제(완료), QR 수거증, 주문 상태 | **새로** |
| 14 | POST | `/orders/scan/` | QR 확인 → 수거 중 | 판매자 본인 | QR 수거증 | **새로** |
| 15 | POST | `/orders/{order_id}/complete/` | 현장 수거 완료 → 수거 완료 | 주문자 본인 | QR 수거증, 주문 상태 | **새로** |
| 16 | POST | `/orders/{order_id}/review/` | 후기 쓰기 | 주문자 본인 | 후기·판매자 프로필, 주문 상태 | **새로** |
| 17 | GET | `/reviews/mine/` | 내가 쓴 후기 | — | — | **없음(11/17 범위에서 뺌)** |
| 18 | GET | `/sellers/{company_id}/` | 판매자 프로필 (평점, 판매 건수) | 누구나 | 후기·판매자 프로필, 상품 상세 | **새로** |
| 19 | GET | `/sellers/{company_id}/reviews/` | 판매자가 받은 후기 목록 | 누구나 | 후기·판매자 프로필 | **새로** |
| — | GET | `/health/`, `/health/db/` | 서버·DB 연결 확인 | 누구나 | 공통 (개발용) | **있음** |

- 로그아웃은 API가 없다. 앱이 저장한 토큰을 지운다. (공통 PRD 3-d)

---

## 1. 공통 규칙

### 1-1. 요청
- JSON으로 보내고 받는다. 사진을 보낼 때만 `multipart/form-data` (#8)
- 로그인이 필요한 API는 헤더에 `Authorization: Bearer <access 토큰>`을 붙인다. (공통 `ApiClient`가 붙임)
- access 토큰은 **60분**, refresh 토큰은 **1일** 동안 쓸 수 있다. (v1 `SIMPLE_JWT`)

### 1-2. 값 모양
| 값 | 모양 | 예 |
|---|---|---|
| 돈 | 정수(원) | `726000` |
| 중량 | **글자**(소수 둘째 자리) | `"120.50"` (v1 DecimalField) |
| 날짜·시각 (받을 때) | ISO 8601, 한국 시각 | `"2026-09-30T14:00:00+09:00"` |
| 날짜·시각 (보낼 때) | ISO 8601, **UTC** | `"2026-09-30T05:00:00.000Z"` (앱 판매 등록 PRD 10-15) |
| 카테고리 | `목재` `금속` `가전` `가구` `물류` | |
| 판매 방식 | `FIXED`(정가) / `TIMESALE`(타임세일) | |
| 상태 등급 | `A` `B` `C` / 판정 전 `null` | |
| 주문 상태 | `WAITING`(대기) / `PICKING_UP`(수거 중) / `COMPLETED`(수거 완료) | |
| 회원 종류 | `company` / `individual` | |

### 1-3. 실패 응답 (Django REST framework 기본 모양)
| 상태 코드 | 모양 | 언제 | 앱이 보여 주는 것 |
|---|---|---|---|
| 400 | 칸별 오류 `{"칸 이름": ["문구"]}` | 입력값이 틀림 | 그 칸 아래에 문구 (`ApiException.fieldErrors`) |
| 400 | `{"detail": "문구"}` | 칸이 아닌 오류 | 문구 그대로 |
| 401 | `{"detail": "문구"}` | 토큰 없음·만료, 로그인 실패 | "로그인이 필요합니다." (로그인 API만 "이메일 또는 비밀번호가 올바르지 않습니다.") |
| 403 | `{"detail": "문구"}` | 권한 없음 | "권한이 없습니다." |
| 404 | `{"detail": "문구"}` | 없는 자재·주문 | "요청한 정보를 찾을 수 없습니다." |
| 500 | (모양 없음) | 서버 오류 | "서버에 문제가 생겼습니다. 잠시 후 다시 시도해 주세요." |

- 앱 쪽 문구는 공통 `ApiClient`(`core/api_client.dart`)가 정한다.
- 아래 API마다 적은 실패는 이 표에 더해 **그 API에서 생기는 것**만 적는다.

### 1-4. 자주 쓰는 모양
**자재** (#6, #7, #8 응답, `MaterialItem`)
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
  "timesale": {
    "start_price": 180000,
    "min_price": 50000,
    "drop_per_hour": 5000,
    "start_at": "2026-11-14T10:00:00+09:00",
    "deadline": "2026-12-04T18:00:00+09:00",
    "is_ended": false
  }
}
```
- 정가: `price`에 판매가, `current_price` = `price`, `timesale` = `null`
- 타임세일: `price` = `null`, `current_price` = 서버가 계산한 지금 가격
  - 지금 가격 = 시작가 − 시간당 하락폭 × 지난 시간(시간 단위, 내림), 최저가 아래로 안 내려감. 마감 뒤에는 마감 때 가격 (v1 `pricing.py`)

**수거 슬롯** (#7, #9, #10 응답, `PickupSlot`)
```json
{ "pickup_id": 31, "pickup_time": "2026-09-30T14:00:00+09:00", "is_reserved": false }
```
- 슬롯 하나 = 1시간. `pickup_time`은 시작 시각. 주문이 연결되면 `is_reserved: true`

**주문** (#11, #12, #13 응답, 새로)
```json
{
  "order_id": 142,
  "qr_code": "EX-260930-0142",
  "order_status": "WAITING",
  "ordered_at": "2026-09-28T11:20:00+09:00",
  "quantity": 12,
  "order_price": 726000,
  "material": {
    "material_id": 7,
    "name": "알루미늄 트러스 300각",
    "category": "금속",
    "sale_type": "FIXED",
    "photo_url": "http://10.0.2.2:8000/media/materials/a.jpg",
    "pickup_location": "KINTEX 제1전시장 4홀"
  },
  "seller": { "company_id": 1, "company_name": "그린스테이지" },
  "pickup": { "pickup_id": 31, "pickup_time": "2026-09-30T14:00:00+09:00" },
  "payment": { "payment_id": 98, "payment_amount": 726000, "payment_method": "CARD" },
  "has_review": false
}
```
- `qr_code`: 수거증 번호이자 QR 코드에 담는 글자 (8장 5)
- `order_price` = 1개 가격 × 수량 (주문 순간 확정), `payment_amount` = `order_price` (수수료 없음, 8장 2·3)

**후기** (#16, #19 응답, 새로)
```json
{
  "review_id": 55,
  "order_id": 142,
  "rating": 5,
  "content": "사진과 상태가 같고 수거 시간도 정확했어요.",
  "created_at": "2026-09-30T16:02:00+09:00",
  "material_name": "화이트 라운지 체어 · 4개 세트",
  "seller": { "company_id": 1, "company_name": "그린스테이지" },
  "buyer_name": "김민지"
}
```

---

## 2. 회원 (있음)

### #1 개인 회원가입 — `POST /auth/individual/signup/` · 누구나 · **있음**
쓰는 프로그램: 회원가입

보내는 값
```json
{ "name": "김에코", "interest_region": "경기도", "interest_category": "목재", "email": "kim@example.com", "password": "abc12345" }
```
받는 값 (201)
```json
{ "individual_id": 3, "name": "김에코", "interest_region": "경기도", "interest_category": "목재", "email": "kim@example.com" }
```
실패
- 400 `{"email": ["이메일을(를) 가진 individual member이(가) 이미 존재합니다."]}` (이미 가입된 이메일, 개인 회원 안에서만 확인)
- 400 `{"password": ["이 필드의 글자 수가 적어도 8 이상인지 확인하십시오."]}`

### #2 기업 회원가입 — `POST /auth/company/signup/` · 누구나 · **있음**
쓰는 프로그램: 회원가입

보내는 값
```json
{ "company_name": "(주)그린전시", "business_number": "1234567890", "manager_name": "박대표", "industry": "공간 · 인테리어 전시", "email": "green@company.com", "password": "abc12345" }
```
받는 값 (201)
```json
{ "company_id": 2, "company_name": "(주)그린전시", "business_number": "1234567890", "manager_name": "박대표", "industry": "공간 · 인테리어 전시", "email": "green@company.com" }
```
실패
- 400 `{"business_number": ["사업자등록번호는 - 없이 숫자 10자리로 입력해 주세요."]}`
- 400 `{"business_number": ["사업자등록번호을(를) 가진 company member이(가) 이미 존재합니다."]}`
- 400 `{"email": ["…이미 존재합니다."]}` (기업 회원 안에서만 확인)

### #3 로그인 — `POST /auth/login/` · 누구나 · **있음**
쓰는 프로그램: 로그인

보내는 값
```json
{ "member_type": "company", "email": "company@ecoex.com", "password": "test1234" }
```
받는 값 (200)
```json
{ "refresh": "eyJ…", "access": "eyJ…", "member_type": "company", "member_id": 1, "name": "(주)그린전시" }
```
- `name`: 개인은 이름, 기업은 상호명
실패
- 401 `{"detail": "이메일 또는 비밀번호가 올바르지 않습니다."}` (회원 종류가 다른 계정도 이 실패)
- 400 `{"member_type": ["…유효하지 않은 선택…"]}`

### #4 토큰 다시 받기 — `POST /auth/token/refresh/` · refresh 토큰 · **있음**
쓰는 프로그램: 공통 (지금 앱은 아직 안 씀, 8장 12)

보내는 값 `{ "refresh": "eyJ…" }` → 받는 값 (200) `{ "access": "eyJ…" }`
실패: 401 `{"detail": "…", "code": "token_not_valid"}` (refresh 토큰 만료 → 다시 로그인)

### #5 내 정보 — `GET /auth/me/` · 로그인 · **있음**
쓰는 프로그램: 마이페이지

받는 값 (200)
```json
{ "member_type": "individual", "individual_id": 3, "name": "김문영", "interest_region": "경기도", "interest_category": "가구", "email": "kim@example.com" }
```
```json
{ "member_type": "company", "company_id": 1, "company_name": "(주)그린전시", "business_number": "1234567890", "manager_name": "박대표", "industry": "공간 · 인테리어 전시", "email": "company@ecoex.com" }
```

---

## 3. 자재 (있음 + 검색 조건 새로)

### #6 자재 목록 — `GET /materials/` · 누구나 · **있음** (검색 조건 일부 **새로**)
쓰는 프로그램: 앱 홈, 자재 검색, 수거 지도

| 조건 | 예 | 상태 |
|---|---|---|
| `category` | `?category=금속` | 있음 |
| `sale_type` | `?sale_type=TIMESALE` | 있음 |
| `q` | `?q=트러스` (상품명에 들어 있는 글자) | **새로** (자재 검색) |
| `sort` | `?sort=deadline`(마감 임박순) / 없으면 최근 등록 순. 할인율순은 없음(11/17 범위에서 뺌) | **새로** (자재 검색) |
| `seller` | `?seller=1` (그 판매자의 자재만) | **새로** (판매자 프로필 "판매 상품 보기") |

받는 값 (200): **자재 목록** `[ {자재}, … ]` (1-4 모양)
- 서버가 판매 중인 것만 준다: 수량 > 0 이고, 정가이거나 마감 전인 타임세일
- 기본 순서: 최근 등록 순 (`material_id` 큰 것부터)
- 페이지 나누기는 하지 않는다. 조건에 맞는 자재를 모두 준다. (8장 10, Figma "다음 자재 20건 불러오기"는 빼거나 앱에서 나눠 보여 준다)

### #7 자재 상세 — `GET /materials/{material_id}/` · 누구나 · **있음**
쓰는 프로그램: 상품 상세, 주문·결제

받는 값 (200): **자재** + `pickup_slots`
```json
{
  "material_id": 7, "name": "알루미늄 트러스 300각", "…": "(1-4 자재 모양과 같음)",
  "pickup_slots": [
    { "pickup_id": 31, "pickup_time": "2026-09-30T14:00:00+09:00", "is_reserved": true },
    { "pickup_id": 32, "pickup_time": "2026-09-30T15:00:00+09:00", "is_reserved": false }
  ]
}
```
- 팔린 자재(수량 0)·마감된 타임세일도 보여 준다. (목록과 다름)
- `pickup_slots`는 지난 시간을 빼고 시간순
- Figma 상품 상세의 판매자 평점·후기 수는 #18을 따로 부른다. (8장 1)
실패: 404 `{"detail": "자재를 찾을 수 없습니다."}`

### #8 자재 등록 — `POST /materials/` · 기업 회원 · **있음**
쓰는 프로그램: 판매 등록 (자세한 칸: `docs/prd/03_판매등록.md` 5장)

보내는 값 (multipart/form-data)
| 칸 | 정가 | 타임세일 |
|---|---|---|
| `photo` (파일: jpg·jpeg·png·webp, 10MB 이하) | 필수 | 필수 |
| `name`, `category`, `sale_type`, `quantity`, `weight_kg`, `pickup_location` | 필수 | 필수 |
| `origin_price` | 앱은 보냄 (서버는 비워도 됨) | 같음 |
| `price` | 필수 | 보내지 않음 |
| `start_price`, `min_price`, `drop_per_hour`, `start_at`, `deadline` | 보내지 않음 | 필수 |

받는 값 (201): **자재** (1-4 모양)
- **Vision AI 상태 등급 (새로, 8장 7)**: 서버가 등록하면서 사진으로 등급을 판정해 `condition_grade`(`A`/`B`/`C`)에 저장하고 응답에 넣는다. (강명진과 확인 예정)
  - 판정에 실패하면 등록은 그대로 하고 `condition_grade`를 `null`로 둔다(앱은 "등급 분석 전"). (강명진과 확인 예정)
  - 지금 v1 서버와 앱은 `null`로 저장·표시한다. 앱 완료 화면은 등급이 있으면 `A급`처럼 보여 준다. (`SellTexts.gradeBadge`)
실패
- 403 `{"detail": "기업 회원만 자재를 등록할 수 있습니다."}`
- 400 `{"price": ["정가 자재는 판매 가격이 필수입니다."]}`
- 400 `{"start_price": ["타임세일 자재는 필수입니다."], …}`
- 400 `{"min_price": ["최저가는 시작가보다 클 수 없습니다."]}`
- 400 `{"deadline": ["마감 시간은 지금보다 뒤여야 합니다."]}`
- 400 `{"photo": ["사진은 jpg, jpeg, png, webp 파일만 올릴 수 있습니다."]}` / `["사진은 10MB 이하만 올릴 수 있습니다."]`

### #9 수거 슬롯 목록 — `GET /materials/{material_id}/pickup-slots/` · 누구나 · **있음**
쓰는 프로그램: 상품 상세, 주문·결제 (수거 시간 고르기)

받는 값 (200): `[ {수거 슬롯}, … ]` (지난 시간 빼고 시간순, `is_reserved`로 "예약 가능 / 선택됨 / 마감" 표시)
실패: 404 `{"detail": "자재를 찾을 수 없습니다."}`

### #10 수거 슬롯 등록 — `POST /materials/{material_id}/pickup-slots/` · 판매자 본인 · **있음**
쓰는 프로그램: 판매 등록

보내는 값 `{ "pickup_times": ["2026-09-30T05:00:00.000Z", "2026-09-30T06:00:00.000Z"] }`
받는 값 (201): `[ {수거 슬롯}, … ]`
실패
- 403 `{"detail": "자재를 등록한 판매자만 수거 시간을 등록할 수 있습니다."}`
- 400 `{"pickup_times": ["지난 시간은 등록할 수 없습니다: 2026-09-30 14:00"]}` / `["요청 안에 같은 시간이 중복되어 있습니다: …"]` / `["이미 등록된 수거 시간입니다: …"]`

---

## 4. 주문·결제·수거 (새로)

### #11 주문·결제 — `POST /orders/` · 로그인(기업·개인) · **새로**
쓰는 프로그램: 주문·결제 (상품 상세 "즉시 구매")

보내는 값
```json
{ "material_id": 7, "pickup_id": 31, "quantity": 12, "payment_method": "CARD" }
```
- 서버가 한 번에(트랜잭션) 처리한다
  1. 주문(`orders`) 저장: 구매자 = 로그인한 회원(`buyer_company` 또는 `buyer_individual`), `order_status` = `WAITING`, `qr_code` 만들기 (8장 5)
     - `order_price` = **1개 가격 × 수량**, 주문 순간에 정해진다 (8장 2). 1개 가격: 정가는 `price`, 타임세일은 그 순간의 지금 가격
     - 남은 수량 안에서 **일부만** 살 수 있다
  2. 결제(`payment`) 저장: `payment_amount` = `order_price` (수수료 없음, 8장 3), `payment_method` (8장 4)
  3. 자재 `quantity`를 주문 수량만큼 줄인다
- 실제 결제(카드사 연동)는 하지 않는다. "결제 완료"로 바로 저장한다. (8장 4)

받는 값 (201): **주문** (1-4 모양)

실패
- 400 `{"pickup_id": ["이미 예약된 수거 시간입니다."]}` (슬롯 하나에 주문 하나, DB `pickup` 유일)
- 400 `{"pickup_id": ["이 자재의 수거 시간이 아닙니다."]}` / `["지난 수거 시간입니다."]`
- 400 `{"quantity": ["남은 수량보다 많이 주문할 수 없습니다."]}` / `["1개 이상이어야 합니다."]`
- 400 `{"detail": "마감된 타임세일입니다."}` / `{"detail": "판매가 끝난 자재입니다."}`
- 400 `{"detail": "내가 등록한 자재는 주문할 수 없습니다."}` (8장 8)
- 404 `{"detail": "자재를 찾을 수 없습니다."}`

### #12 내 주문 목록 — `GET /orders/` · 로그인 · **새로**
쓰는 프로그램: 마이페이지 (주문 내역)

받는 값 (200): `[ {주문}, … ]` 로그인한 회원이 **산** 주문만, 최근 주문 순
- 기업 회원이 **판** 주문 목록은 8장 11

### #13 주문 상세 — `GET /orders/{order_id}/` · 주문자 본인, 그 자재 판매자 · **새로**
쓰는 프로그램: 주문·결제(결제·예약 완료 화면), QR 수거증, 주문 상태

받는 값 (200): **주문** (1-4 모양)
- QR 수거증: `qr_code`를 QR 이미지로 만들어 보여 준다(앱). 전시장·자재명·예약 슬롯은 `material`·`pickup`에서
- 주문 상태: `order_status`로 대기 → 수거 중 → 수거 완료 단계를 그린다 (#14, #15)
실패
- 403 `{"detail": "내 주문만 볼 수 있습니다."}`
- 404 `{"detail": "주문을 찾을 수 없습니다."}`

### #14 QR 확인 (수거 중) — `POST /orders/scan/` · 판매자 본인 · **새로**
쓰는 프로그램: QR 수거증 (마이페이지 기업 회원의 "QR 스캔" 버튼으로 들어가는 스캔 화면, 8장 6)

판매자가 현장에서 구매자의 QR을 찍으면, QR에 담긴 `qr_code`를 보낸다.

보내는 값 `{ "qr_code": "EX-260930-0142" }`
받는 값 (200): **주문** (1-4 모양, `order_status`: `PICKING_UP`)
실패
- 400 `{"qr_code": ["QR 번호를 보내 주세요."]}` (`qr_code`를 보내지 않음, 서버 PRD 05 10-31)
- 400 `{"detail": "대기 중인 주문만 수거를 시작할 수 있습니다."}` (이미 수거 중·완료)
- 403 `{"detail": "내가 판매한 자재의 주문만 확인할 수 있습니다."}`
- 404 `{"detail": "주문을 찾을 수 없습니다."}` (없는 QR)

### #15 현장 수거 완료 — `POST /orders/{order_id}/complete/` · 주문자 본인 · **새로**
쓰는 프로그램: QR 수거증("현장 수거 완료" 버튼), 주문 상태 (8장 6)

보내는 값: 없음
받는 값 (200): **주문** (1-4 모양, `order_status`: `COMPLETED`)
- 수거 중(`PICKING_UP`)일 때만 완료로 바꾼다. 대기 → 완료로 건너뛰지 않는다.
실패
- 400 `{"detail": "수거 중인 주문만 완료할 수 있습니다."}`
- 403 `{"detail": "내 주문만 완료할 수 있습니다."}`
- 404 `{"detail": "주문을 찾을 수 없습니다."}`

---

## 5. 후기·판매자 (새로)

### #16 후기 쓰기 — `POST /orders/{order_id}/review/` · 주문자 본인 · **새로**
쓰는 프로그램: 후기·판매자 프로필 (주문 상태 화면의 "판매자 후기 작성" 버튼 → 후기 모달)

보내는 값 `{ "rating": 5, "content": "사진과 상태가 같고 수거 시간도 정확했어요." }`
- `rating` 1~5 필수, `content` 500자까지, 비워도 됨 (DB `review`)

받는 값 (201): **후기** (1-4 모양)
실패
- 400 `{"detail": "수거가 완료된 주문만 후기를 쓸 수 있습니다."}`
- 400 `{"detail": "이미 후기를 쓴 주문입니다."}` (주문 하나에 후기 하나, DB `order` 유일)
- 400 `{"rating": ["1에서 5 사이로 입력해 주세요."]}` / `{"content": ["500자 이하로 입력해 주세요."]}`
- 403 `{"detail": "내 주문에만 후기를 쓸 수 있습니다."}`

### #17 내가 쓴 후기 — `GET /reviews/mine/` · **없음(11/17 범위에서 뺌)**
마이페이지에서 쓰지 않아 만들지 않는다. 번호는 다른 문서와 맞추려고 남긴다.

### #18 판매자 프로필 — `GET /sellers/{company_id}/` · 누구나 · **새로**
쓰는 프로그램: 후기·판매자 프로필, 상품 상세(판매자 카드)

받는 값 (200)
```json
{
  "company_id": 1,
  "company_name": "그린스테이지",
  "industry": "공간 · 인테리어 전시",
  "sales_count": 128,
  "rating_average": 4.8,
  "review_count": 24,
  "selling_count": 18
}
```
- `sales_count`: 수거 완료된 주문 수 (8장 13)
- `rating_average`: 받은 후기 평점 평균, 소수 첫째 자리. 후기가 없으면 `null`
- `selling_count`: 지금 판매 중인 자재 수 ("판매 상품 18개 보기" → #6 `?seller=1`)
- Figma의 소개 글("전시 공간의 가치를…")은 DB에 칸이 없다. (8장 14)
실패: 404 `{"detail": "판매자를 찾을 수 없습니다."}`

### #19 판매자가 받은 후기 — `GET /sellers/{company_id}/reviews/` · 누구나 · **새로**
쓰는 프로그램: 후기·판매자 프로필 ("구매 후기 24")

받는 값 (200): `[ {후기}, … ]` 최근 순 (`buyer_name`: 개인은 이름, 기업은 상호명, 8장 15)
실패: 404 `{"detail": "판매자를 찾을 수 없습니다."}`

---

## 6. 프로그램별로 쓰는 API

| 프로그램 | 쓰는 API |
|---|---|
| 공통 | #4, `/health/` |
| 로그인 | #3 |
| 회원가입 | #1, #2 |
| 판매 등록 | #8, #10 |
| 앱 홈 | #6 |
| 상품 상세 | #7, #9, #18 → 구매는 #11 |
| 수거 지도 | #6 (좌표 없이 `pickup_location` 주소로 지도 표시, 8장 16) → 누르면 상품 상세(#7) |
| 주문·결제 | #7 또는 #9(수거 시간 고르기), #11, #13 |
| QR 수거증 | #13, #14(판매자), #15(구매자). 스캔 화면은 마이페이지(기업 회원)의 "QR 스캔"에서 들어감 |
| 주문 상태 | #13 → QR 수거증 화면, "판매자 후기 작성" → 후기 모달(#16) |
| 마이페이지 | #5, #12 / 기업 회원 "QR 스캔" → QR 수거증 스캔 화면(#14) (로그아웃은 앱에서 토큰 삭제) |
| 후기·판매자 프로필 | #16, #18, #19, #6(`?seller=`) |
| 자재 검색 | #6 (`q`, `category`, `sort=deadline`) |
| Vision AI 상태 등급 | #8 (등록할 때 서버가 판정, 강명진과 확인 예정) |

## 7. 더미 만들기 안내
- 앱의 각 서비스는 `ApiConfig.useDummy = true`이면 서버 대신 **이 문서의 받는 값과 같은 JSON**을 만들어 돌려준다. (예: `features/home/home_service.dart`)
- 자재 더미는 `DummyMaterialStore`(`features/sell/dummy_material_store.dart`), 주문 더미는 `DummyOrderStore`(`features/order/dummy_order_store.dart`)를 같이 쓴다. (예시 자재 6개·수거 슬롯·예시 주문 4개 + 등록한 자재·주문)
- 계정 더미는 `DummyAccountStore`(`features/login/dummy_account_store.dart`): `personal@ecoex.com` / `company@ecoex.com`, 비밀번호 `test1234`
- 실패 더미는 서버와 같은 모양(`ApiException(문구, statusCode: 400, fieldErrors: {...})`)으로 던진다.

---

## 8. 정한 것 (2026-11-15, 17개)

### 8-1. 팀에서 정한 것 (6개)
| # | 무엇 | 정한 것 | 관련 API |
|---|---|---|---|
| 2 | 주문 가격과 수량 | 판매가는 **1개 가격**. 일부 수량 구매 가능. 주문 가격 = 1개 가격 × 수량 (주문 순간 확정, 타임세일은 그 순간의 지금 가격) | #11 |
| 3 | 현장 운영 예약 수수료 | **빼기**. `payment_amount` = `order_price` | #11, #13 |
| 6 | 주문 상태를 누가 바꾸는지 | 판매자가 QR을 확인하면 **수거 중**(#14), 구매자가 "현장 수거 완료"를 누르면 **수거 완료**(#15). 대기 → 완료로 건너뛰지 않음 | #14, #15 |
| 7 | Vision AI 판정 때와 방법 | **자재 등록할 때 서버가 판정해서 저장**(#8). 따로 판정 API는 없음. **강명진과 확인 예정** | #8 |
| 10 | 목록 페이지 나누기 | **하지 않음**. #6은 지금처럼 목록 전체를 돌려줌 (앱 홈 그대로) | #6 |
| 16 | 수거 지도 좌표 | **저장하지 않음**. `pickup_location` 주소만 쓰고 지도는 주소로 표시 | #6, #7 |

### 8-2. 추천안대로 정한 것 (11개)
| # | 무엇 | 정한 것 | 설명하기 쉬운가 | 관련 API |
|---|---|---|---|---|
| 1 | 상품 상세의 판매자 평점·후기 수 | 상품 상세가 #18을 **따로 부른다**. 이미 있는 #7은 바꾸지 않는다 | 예: "판매자 정보는 판매자 API에서" | #7, #18 |
| 4 | 결제 방법 값, 실제 결제 | `payment_method`는 `CARD`(카드)·`BANK_TRANSFER`(계좌이체) 두 가지, 기업·개인 모두 고를 수 있음. 실제 결제(PG) 없이 "결제 완료"로 저장 | 예: 글자 값 2개 | #11 |
| 5 | QR·수거증 번호 | `qr_code` = `EX-수거날짜(YYMMDD)-주문번호 4자리` (예: `EX-260930-0142`). 수거증 번호와 QR 내용으로 같이 씀 | 예: 화면 번호 = QR 내용 | #11, #13, #14 |
| 8 | 판매자가 자기 자재를 사는 것 | **막는다**. 400 "내가 등록한 자재는 주문할 수 없습니다." | 예 | #11 |
| 9 | "할인율 높은순"의 할인율 | **11/17 범위에서 뺌 (할인율순 없음).** 정가: (원가 − 판매가) ÷ 원가, 타임세일: (시작가 − 지금 가격) ÷ 시작가. 원가가 없으면 0%로 보고 맨 뒤 | 예: 식 2개 | #6 |
| 11 | 기업 회원의 "판매한 주문" 목록 | 프로그램 목록에 없으므로 **이번에는 만들지 않음**. #12는 산 주문만 | 예 | #12 |
| 12 | 토큰 다시 받기 | 401을 받으면 **로그인 화면으로** 보낸다. #4는 쓰지 않음 (발표 전 다시 로그인) | 예: 토큰 갱신 코드가 없음 | #4 |
| 13 | 판매자 "누적 판매" 건수 | **수거 완료된 주문 수** | 예 | #18 |
| 14 | 판매자 소개 글 | **빼고** 업종(`industry`)을 보여 준다 | 예: DB에 있는 칸만 | #18 |
| 15 | 후기 작성자 이름 | 개인은 가운데 글자를 가린다(예: `김*지`), 기업은 상호명 그대로 | 예: 한 줄 규칙 | #19 |
| 17 | 찜(하트), 사진 여러 장, "S급"·"검수 완료" | **뺀다**. 사진 1장, 등급은 `A`/`B`/`C` | 예: DB에 있는 것만 | #7 |
