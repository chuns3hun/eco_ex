# 에코엑스 서버 (Django)

앱(app/)이 부르는 API 서버다. Django + DRF + JWT, DB는 MariaDB.
API 목록은 `docs/API명세.md`, 서버 PRD는 `docs/prd/05_공통서버.md`에 있다.

## 폴더

```
backend/
  config/      설정(settings.py)과 주소(urls.py)
  core/        모델, 시리얼라이저, 화면별 API(views.py), 테스트(tests/)
  deploy/      GCP 서버용 systemd 설정 (ecoex.service)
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
| DJANGO_DEBUG | 개발 중에는 True (오류 화면이 자세히 나온다). 서버는 False |
| DB_NAME, DB_USER, DB_PASSWORD, DB_HOST, DB_PORT | 내 PC의 MariaDB 정보 |
| GEMINI_API_KEY | Vision AI 등급 판정용(Google Gemini). 비워 두면 등급 없이 등록된다 |
| GEMINI_MODEL | Gemini 모델 이름. 비워 두면 gemini-3.5-flash-lite |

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

## GCP 서버에 올리기

서버는 GCP VM 한 대다. 같은 VM 안의 MariaDB 10.11(DB `eco_ex`, 계정 `ecoex@localhost`)을 쓰고,
gunicorn이 `0.0.0.0:8000`에서 API를 받는다. nginx는 쓰지 않는다.
systemd 설정 파일은 `backend/deploy/ecoex.service`다 (꺼지면 3초 뒤 다시 켜고, VM을 다시 켜도 자동 시작).

아래에서 `<사용자>`는 VM의 리눅스 사용자 이름이다. `whoami`로 확인한다.
비밀번호와 키는 명령이나 서비스 파일에 쓰지 않고 `backend/.env`에만 둔다.

### A. 이미 설치된 지금 서버

이미 `/home/<사용자>/eco_ex`에 코드, `venv`, `.env`(서버용 SECRET_KEY, DB 정보)가 있고 8000번 방화벽도 열려 있다.

```bash
cd ~/eco_ex
git pull
cd backend
source venv/bin/activate
pip install -r requirements.txt        # gunicorn이 새로 깔린다
nano .env                              # DJANGO_DEBUG=False 로만 바꾸고 저장
python manage.py migrate
```

runserver로 켜 둔 것이 있으면 먼저 끈다 (8000번을 두 개가 쓰면 안 된다).

systemd에 등록한다. 첫 줄의 `sed`가 `<사용자>`를 지금 사용자 이름으로 바꿔서 복사한다.

```bash
sed "s/<사용자>/$(whoami)/g" deploy/ecoex.service | sudo tee /etc/systemd/system/ecoex.service
sudo systemctl daemon-reload
sudo systemctl enable --now ecoex      # 지금 켜고, VM을 다시 켜도 자동으로 켠다
```

확인한다.

```bash
sudo systemctl status ecoex            # active (running) 이면 성공
curl http://127.0.0.1:8000/api/v1/health/      # {"status": "ok"}
curl http://127.0.0.1:8000/api/v1/health/db/   # 표 목록
```

- 내 PC에서 `http://<서버 외부 IP>:8000/api/v1/health/`도 열어 본다.
- 앱에서 자재 사진이 보이는지도 본다 (`/media/` 주소).

### B. 처음 설치하는 경우

새 VM에 처음부터 설치할 때만 한다. (Debian/Ubuntu 기준)

1. 프로그램 설치

   ```bash
   sudo apt update
   sudo apt install -y git python3 python3-venv mariadb-server
   ```

2. DB와 계정 만들기. `비밀번호`는 직접 정해서 넣고, 같은 값을 아래 `.env`의 `DB_PASSWORD`에 쓴다.

   ```bash
   sudo mariadb
   ```
   ```sql
   CREATE DATABASE eco_ex CHARACTER SET utf8mb4;
   CREATE USER 'ecoex'@'localhost' IDENTIFIED BY '비밀번호';
   GRANT ALL PRIVILEGES ON eco_ex.* TO 'ecoex'@'localhost';
   FLUSH PRIVILEGES;
   EXIT;
   ```

3. 코드와 가상환경

   ```bash
   cd ~
   git clone https://github.com/chuns3hun/eco_ex.git
   cd eco_ex/backend
   python3 -m venv venv
   source venv/bin/activate
   pip install -r requirements.txt
   ```

4. `.env` 만들기

   ```bash
   cp .env.example .env
   python -c "import secrets; print(secrets.token_urlsafe(50))"   # 나온 글자를 SECRET_KEY로 쓴다
   nano .env
   ```

   | 이름 | 서버 값 |
   |---|---|
   | DJANGO_SECRET_KEY | 위에서 만든 글자 (내 PC와 다른 값) |
   | DJANGO_DEBUG | False |
   | DB_NAME, DB_USER | eco_ex, ecoex |
   | DB_PASSWORD | 2번에서 정한 비밀번호 |
   | DB_HOST, DB_PORT | 127.0.0.1, 3306 |
   | GEMINI_API_KEY | Vision AI 키 (Google Gemini, 비워 두면 등급 없이 등록) |
   | GEMINI_MODEL | Gemini 모델 (비워 두면 gemini-3.5-flash-lite) |

5. 표 만들기와 예시 데이터

   ```bash
   python manage.py migrate
   python manage.py seed      # 발표용 예시 데이터가 필요할 때만
   ```

6. GCP 방화벽에서 TCP 8000번을 연다 (VPC 네트워크 → 방화벽 규칙).

7. systemd 등록과 확인은 위 **A**의 "systemd에 등록한다"부터 똑같이 한다.

### 코드를 고친 뒤 서버에 반영하기

```bash
cd ~/eco_ex && git pull
cd backend && source venv/bin/activate
pip install -r requirements.txt
python manage.py migrate
sudo systemctl restart ecoex
```

### 로그 보기

```bash
sudo journalctl -u ecoex -f     # 실시간 (Ctrl+C로 나가기)
sudo journalctl -u ecoex -n 100 # 마지막 100줄
```

### DEBUG=False에서 달라지는 것

- **오류 화면:** 노란 디버그 페이지 대신 짧은 "Server Error (500)"만 나온다. 자세한 오류는 위 로그에서 본다. API의 400·401·404 응답은 지금처럼 JSON이다.
- **SECRET_KEY:** `.env`에 꼭 있어야 한다. 비어 있으면 서버가 켜지지 않는다.
- **ALLOWED_HOSTS:** `['*']`이라 어떤 주소로 불러도 받는다. 바꾸지 않았다.
- **업로드 사진(`/media/`):** DEBUG와 상관없이 Django가 직접 보낸다 (`config/urls.py`).
- **관리자 화면(`/admin/`):** CSS가 나오지 않아 모양이 깨진다. 앱은 쓰지 않으므로 그대로 둔다.
