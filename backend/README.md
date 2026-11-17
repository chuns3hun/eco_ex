# 에코엑스 서버 (Django)

앱(app/)이 부르는 API 서버다. Django + DRF + JWT, DB는 MariaDB.
API 목록은 `docs/API명세.md`, 서버 PRD는 `docs/prd/05_공통서버.md`에 있다.

## 폴더

```
backend/
  config/      설정(settings.py)과 주소(urls.py)
  core/        모델, 시리얼라이저, 화면별 API(views.py), 테스트(tests/)
  .env         비밀번호·키 (커밋하지 않는다. .env.example을 복사해서 만든다)
```

## 처음 한 번

```bash
cd backend
python -m venv venv
venv\Scripts\activate
pip install -r requirements.txt
copy .env.example .env
```

`.env`에 값을 채운다.

| 이름 | 뜻 |
|---|---|
| DJANGO_SECRET_KEY | 아무 긴 글자 (JWT 서명에 쓴다) |
| DJANGO_DEBUG | 개발 중에는 True (업로드 사진을 Django가 직접 보내 준다) |
| DB_NAME, DB_USER, DB_PASSWORD, DB_HOST, DB_PORT | 내 PC의 MariaDB 정보 |
| OPENAI_API_KEY | Vision AI 등급 판정용. 비워 두면 등급 없이 등록된다 |

MariaDB에 `eco_ex` 데이터베이스를 만든 뒤 표를 만든다.

```bash
python manage.py migrate
```

발표용 예시 데이터를 넣는다 (앱 더미와 같음: 계정 2개, 자재 6개, 수거 슬롯, 주문 4개).

```bash
python manage.py seed
```

- 계정: `personal@ecoex.com`(김에코), `company@ecoex.com`((주)그린전시), 비밀번호 `test1234`
- 다시 실행하면 예시 계정 2개가 만든 자재·주문·후기를 지우고 지금 시각 기준으로 새로 넣는다. 다른 계정 데이터는 그대로.

## 서버 켜기

```bash
python manage.py runserver 0.0.0.0:8000
```

- 확인: http://127.0.0.1:8000/api/v1/health/ → `{"status": "ok"}`
- DB 확인: http://127.0.0.1:8000/api/v1/health/db/ → 표 목록
- 에뮬레이터 앱은 `10.0.2.2:8000`으로 부른다 (`app/lib/core/api_config.dart`).

## 테스트

```bash
python manage.py test core
```

테스트는 MariaDB를 쓰지 않는다. SQLite를 메모리에 만들어 쓰고 끝나면 지운다.
`.env`가 없어도 돌아간다 (`config/settings.py` 맨 아래).
