# 에코엑스 (EcoEx) 프로젝트 규칙

모든 작업은 docs/구현가이드라인_1102.md(교수님 구현 가이드라인)를 기준으로 한다.

전시장에서 버려지는 자재·소품을 거래하는 앱이다.
전시 자재는 정가로, 전시 소품은 마감에 맞춰 시간마다 가격이 내려가는 타임세일로 판매한다.
판매는 기업 회원만 하고, 구매는 기업·개인 회원 모두 한다.

## 폴더
- app/ : Flutter 앱
- backend/ : Django REST API 서버
- 이 폴더(C:\eco_ex) 밖의 파일은 읽거나 수정하지 않는다. 특히 수업 과제 파일은 절대 건드리지 않는다.

## 작업 방식
- 모든 답변은 한국어로 한다.
- 한 번에 한 단계씩 진행한다. 한 단계가 끝나면 결과를 보여 주고, 다음 단계로 넘어가기 전에 확인을 받는다.
- 코드를 바꾸기 전에 어떤 파일을 왜 바꾸는지 먼저 설명한다.
- 바꾼 코드가 어떻게 동작하는지 쉽게 설명한다. 발표 때 직접 설명할 수 있어야 한다.
- 한 번에 하나의 기능만 작업한다. 요청받지 않은 파일은 수정하지 않는다.
- 새 프로그램은 docs/prd/에 PRD를 먼저 쓰고, 단계별 프롬프트대로 진행한다.
- main 브랜치에서 직접 작업하지 않는다. 기능별 브랜치(feature/기능이름)에서 작업한다.
- 커밋과 push는 확인을 받은 뒤에 한다.

## 공통 규칙
- 비밀번호, API 키는 코드에 직접 쓰지 않는다. backend/.env에서 읽는다.
- 화면에 보이는 글자는 한국어로 쓴다.

## 백엔드 (backend/)
- Python 3.12, Django 6.1, Django REST Framework, Simple JWT, MariaDB(PyMySQL)
- 가상환경: C:\Users\a2738\venv (실행 전 venv\Scripts\activate)
- 서버 실행: python manage.py runserver 0.0.0.0:8000
- Django는 화면을 만들지 않는다. 앱 전용 JSON API만 만든다.
- 모든 API 주소는 /api/v1/ 으로 시작한다.
- 앱 코드는 core 앱에 둔다.
- DB 테이블은 core/models.py의 8개가 기준이다. 중간발표 최종 ERD와 같으며, 테이블이나 컬럼을 임의로 추가·삭제하지 않는다.
  - company_member, individual_member, material, timesale, pickup_slot, orders, payment, review
- 모델을 바꿔야 하면 먼저 이유를 설명하고 허락을 받은 뒤 makemigrations, migrate를 한다.
- 비밀번호는 Django의 make_password로 해시해서 password_hash에 저장한다.
- 인증: core/authentication.py의 MemberJWTAuthentication을 쓴다. 토큰에는 member_type(company/individual)과 member_id가 들어 있다. 로그인한 회원은 request.user로 가져온다.

## 앱 (app/)
- 가이드라인 4장 1단계 규칙: 너는 시니어 Flutter 개발자다. 상태 관리는 Provider를 쓰고, UI는 Material 3 디자인 가이드를 준수한다. 중간에 코딩 스타일을 바꾸지 않는다.
- Flutter, Dart, Material 3
- 상태 관리는 Provider를 쓴다. (가이드라인은 Provider 또는 Bloc. 팀 확정 전 임시로 Provider)
- 서버 통신은 http 패키지를 쓰고, 서버 주소는 lib/core/api_config.dart의 ApiConfig.baseUrl만 사용한다.
- 에뮬레이터에서 서버 주소는 http://10.0.2.2:8000/api/v1
- 에뮬레이터 실행(PowerShell): & "$env:LOCALAPPDATA\Android\Sdk\emulator\emulator.exe" -avd Medium_Phone -gpu swiftshader_indirect
- lib 폴더 구조
  - core/ : 서버 주소, 공통 설정, 공통 함수
  - models/ : 서버 데이터, 화면의 정적 텍스트·이벤트를 담는 클래스
  - views/ : 화면
  - features/ : 기능별 코드
- 화면은 Figma 디자인을 기준으로 만든다.
- 프로그램 하나는 공통 5단계로 진행한다. (docs/prd/README.md)
  1. 설계: Figma와 API를 대조해 화면 구성, 파일 목록, 애매한 점을 정리한다 (코드 변경 없음)
  2. 레이아웃: 더미 데이터로 화면만 만든다
  3. 모델 분리: 화면의 데이터·정적 텍스트·이벤트를 Dart 클래스로 분리한다
  4. 로직 연결: API 연결, 로딩, 성공/실패 메시지
  5. 확인·통합: 에뮬레이터 확인, 수정, PR로 main에 병합
- 아래 화면 3단계는 공통 5단계 중 2~4단계(레이아웃 → 모델 분리 → 로직 연결)다.
- 화면을 만들 때는 가이드라인 4장 2단계 순서대로 한다.
  1. 화면 레이아웃만 (더미 데이터)
  2. 화면의 정적 텍스트와 이벤트를 Dart 클래스(모델)로 분리
  3. 로딩·성공/실패 메시지 로직 연결 (API 연결)
- 2단계와 3단계는 따로 진행하고, 단계마다 결과를 보고한 뒤 다음으로 넘어간다.
- Figma 모양과 같게 나오면 Material 3 기본 부품(NavigationBar, SegmentedButton, ChoiceChip 등)을 쓴다.
- 기존 화면의 글자 분리·M3 부품·중복 정리는 가이드라인 5단계(리팩토링)에서 한다.

## 현재 진행 상황
- 완료: 개발 환경, 테이블 8개 생성, 회원가입·로그인 API (main 병합 완료)
  - POST /api/v1/auth/company/signup/ : 기업 회원가입
  - POST /api/v1/auth/individual/signup/ : 개인 회원가입
  - POST /api/v1/auth/login/ : {member_type, email, password} → access, refresh 토큰
  - POST /api/v1/auth/token/refresh/ : 토큰 재발급
  - GET /api/v1/auth/me/ : 내 정보 (토큰 필요)
- 완료: 자재 API (main 병합 완료)
  - GET /api/v1/materials/ : 자재 목록 (누구나). 수량 0, 마감된 타임세일 제외. ?category=, ?sale_type= 필터
  - GET /api/v1/materials/<id>/ : 자재 상세 (누구나). 모든 자재 + pickup_slots
  - POST /api/v1/materials/ : 자재 등록 (기업 회원만, multipart). 사진은 backend/media/materials/에 저장, TIMESALE이면 타임세일 정보도 저장
  - GET /api/v1/materials/<id>/pickup-slots/ : 수거 슬롯 조회 (누구나). 지난 시간 제외, 시간순, is_reserved
  - POST /api/v1/materials/<id>/pickup-slots/ : 수거 슬롯 등록 (그 자재의 판매자만). {"pickup_times": [...]}
  - 타임세일 현재 가격은 core/pricing.py에서 응답할 때 계산한다 (DB에 저장하지 않음)
- 완료: 로그인·회원가입 화면 (앱, main 병합 완료)
  - 로그인: 개인/기업 토글, 토큰은 flutter_secure_storage에 저장, 로그인 후 아래 탭 화면(views/main/main_tab_screen.dart)
  - 회원가입: 개인/기업 폼, 앱에서 입력 검사(비밀번호 영문+숫자 8자 이상, 사업자번호 숫자 10자리 형식만), 가입 완료 → 로그인 화면에 회원 종류·이메일 미리 채움
  - 관심 품목은 자재 카테고리 5개 중 하나(models/material_category.dart), 관심 지역은 17개 시·도
- 완료: 판매 등록 화면 (앱, main 병합 완료)
  - 아래 탭의 "등록"으로 들어간다(기업 회원만, 개인 회원은 안내만). 전시 소품 탭 = TIMESALE, 전시 자재 탭 = FIXED
  - 사진 1장(image_picker, 카메라/갤러리), multipart 업로드는 core/api_client.dart의 postMultipart
  - 등록 순서: ① POST /materials/ → ② POST /materials/<id>/pickup-slots/. ②만 실패하면 자재는 다시 만들지 않고 슬롯만 재시도(features/sell/sell_provider.dart)
  - 시각은 한국 시각으로 보고 +09:00을 붙여 보낸다(core/formatters.dart). 타임세일 start_at = 등록하는 순간
  - 상품 설명 칸은 ERD에 컬럼이 없어 뺐다. 상태 등급(Vision AI)은 "등급 분석 전"으로 표시
  - 등록 완료 화면(views/sell/sell_complete_screen.dart). "등록 자재 확인"은 상품 상세 화면이 생기면 연결
  - Figma 화면 PNG는 docs/figma/에 있다
- 완료: 앱 홈 화면(자재 목록) (feature/app-home 브랜치, main 병합 전)
  - 로그인 후 아래 탭 화면: 홈 / 지도 / 등록 / 에코봇 / 마이페이지
    - 홈: GET /materials/ 목록을 전시 자재(정가)·전시장 소품(타임세일) 구역으로 나눠 가로 스크롤 카드로 보여 줌
    - 지도·에코봇: 화면이 없어 "준비 중" 안내
    - 등록: 판매 등록 화면 (기업 회원만)
    - 마이페이지: 임시로 views/temp_home_screen.dart (내 정보 확인, 로그아웃). Figma 마이페이지는 나중에
  - 카드: photo_url 사진(못 불러오면 회색 상자), 등급 null이면 "등급 분석 전", 취소선 가격(원가, 없으면 타임세일 시작가)
  - 타임세일 남은 시간: 24시간 미만 00:45:12 / 이상 D-20 / 지나면 "마감" (core/formatters.dart), 1초 타이머로 갱신
  - 로딩·빈 목록·실패("다시 시도")·당겨서 새로고침 (features/home/home_provider.dart)
  - 검색창·카테고리 아이콘은 검색 화면이 없어 "준비 중" 안내. Figma의 장소 선택·알림·전시 배너·검수 배너는 데이터가 없어 뺐다
- 테스트 계정 (로컬 DB, 비밀번호 모두 test1234)
  - 기업: company@example.com (테스트 자재 1·2·5·6·7·8번의 판매자), company2@example.com, signup_company@example.com
  - 개인: test@example.com, signup_person@example.com
- 테스트 자재 (로컬 DB)
  - 1번: 원목 합판 (정가), 2번: 전시용 조명 스탠드 (타임세일, 마감이 지나 목록에서 빠짐)
  - 5번: [실서버 확인] 알루미늄 트러스 300각 (정가 726,000원, 사진, 수거 슬롯 2개)
  - 6번: [실서버 확인] 화이트 라운지 체어 4개 (타임세일 160,000 → 최저 88,000, 시간당 10,000원, 사진, 수거 슬롯 2개)
  - 7번: 이름·수거 장소가 "1"인 타임세일 (에뮬레이터에서 직접 등록한 테스트)
  - 8번: 테스트 원목 의자 (타임세일 150,000 → 최저 60,000, 시간당 200원, 사진, 수거 슬롯 2개)
  - 타임세일 자재는 마감이 지나면 목록에서 빠진다
- 다음: 상품 상세 화면
- 아직 안 한 것: 사업자등록번호 국세청 진위 확인, 서버 배포(AWS 또는 구글 클라우드 미정), Vision API 연동
