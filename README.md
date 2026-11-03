# 에코엑스 (EcoEx)

전시장에서 버려지는 자재·소품을 AI 상태 등급과 D-Day 타임세일로 거래하고, 수거 예약과 QR 수거까지 연결하는 앱

## 폴더 구조

```
eco_ex/
├── app/       Flutter 앱
└── backend/   Django REST API 서버
```

## 개발 환경

| 구분 | 사용 |
|---|---|
| Front-end | Flutter (Dart) |
| Back-end | Python, Django REST Framework, Simple JWT |
| DBMS | MariaDB |
| 서버 | AWS |

## 백엔드 실행

1. MariaDB에 `eco_ex` DB 만들기

```sql
CREATE DATABASE eco_ex DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
```

2. 가상환경과 패키지 설치

```
cd backend
python -m venv venv
venv\Scripts\activate
pip install -r requirements.txt
```

3. `.env.example`을 복사해서 `.env`를 만들고 값 채우기

```
copy .env.example .env
```

SECRET_KEY는 아래 명령으로 만들 수 있음

```
python -c "from django.core.management.utils import get_random_secret_key; print(get_random_secret_key())"
```

4. 테이블 만들고 서버 실행

```
python manage.py migrate
python manage.py runserver 0.0.0.0:8000
```

5. 확인: http://localhost:8000/api/v1/health/db/

## 앱 실행

```
cd app
flutter pub get
flutter run
```

- 에뮬레이터에서 서버 주소는 `http://10.0.2.2:8000/api/v1` (`lib/core/api_config.dart`)
- 실제 폰은 서버를 켠 컴퓨터의 내부 IP로 바꾸고 같은 와이파이에 연결

## 브랜치 규칙

- main에 직접 작업하지 않기
- 기능마다 브랜치 만들어서 작업: `feature/login`, `feature/material` 등
- main에 합치는 건 월요일 회의 때