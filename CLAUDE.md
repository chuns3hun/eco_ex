# 에코엑스 (EcoEx) 프로젝트 규칙

전시장에서 버려지는 자재·소품을 거래하는 앱이다.
전시 자재는 정가로, 전시 소품은 마감에 맞춰 시간마다 가격이 내려가는 타임세일로 판매한다.
판매는 기업 회원만 하고, 구매는 기업·개인 회원 모두 한다.

## 폴더
- app/ : Flutter 앱
- backend/ : Django REST API 서버

## 공통 작업 규칙
- 한 번에 하나의 기능만 작업한다. 요청받지 않은 파일은 수정하지 않는다.
- 코드를 바꾸기 전에 어떤 파일을 왜 바꾸는지 먼저 설명한다.
- 비밀번호, API 키는 코드에 직접 쓰지 않는다. backend/.env에서 읽는다.
- 화면에 보이는 글자는 한국어로 쓴다.

## 백엔드 (backend/)
- Python 3.12, Django 6.1, Django REST Framework, Simple JWT, MariaDB(PyMySQL)
- Django는 화면을 만들지 않는다. 앱 전용 JSON API만 만든다.
- 모든 API 주소는 /api/v1/ 으로 시작한다.
- 앱 코드는 core 앱에 둔다.
- DB 테이블은 core/models.py의 8개가 기준이다. 중간발표 최종 ERD와 같으며, 테이블이나 컬럼을 임의로 추가·삭제하지 않는다.
  - company_member, individual_member, material, timesale, pickup_slot, orders, payment, review
- 모델을 바꿔야 하면 먼저 이유를 설명하고 허락을 받은 뒤 makemigrations, migrate를 한다.
- 비밀번호는 Django의 make_password로 해시해서 password_hash에 저장한다.

## 앱 (app/)
- Flutter, Dart, Material 3
- 상태 관리는 Provider를 쓴다.
- 서버 통신은 http 패키지를 쓰고, 서버 주소는 lib/core/api_config.dart의 ApiConfig.baseUrl만 사용한다.
- lib 폴더 구조
  - core/ : 서버 주소, 공통 설정, 공통 함수
  - models/ : 서버 데이터를 담는 클래스
  - views/ : 화면
  - features/ : 기능별 코드
- 화면은 Figma 디자인을 기준으로 만든다.
- 화면을 만들 때는 순서대로 한다.
  1. 화면 레이아웃만 (더미 데이터)
  2. 데이터를 모델 클래스로 분리
  3. 버튼 동작, 로딩, 성공/실패 메시지 연결