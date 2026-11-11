# 에코엑스 (EcoEx)

산업전시회가 끝난 뒤 버려지는 철거 자재와 전시품을 거래하는 재활용 플랫폼입니다.
기업 회원은 자재를 팔고, 기업·개인 회원은 자재를 사서 현장에서 수거해 갑니다.

- 앱: Flutter (상태 관리 Provider, UI Material 3) — `app/`
- 서버: Django REST API, DB: MariaDB (앱은 서버를 통해서만 데이터를 주고받습니다)
- 팀원: 천세훈, 강명진, 김문영, 김영훈

## 문서
| 문서 | 내용 |
|---|---|
| [docs/구현가이드라인_1102.md](docs/구현가이드라인_1102.md) | 교수님 구현 가이드라인 (모든 작업의 기준) |
| [docs/prd/00_공통기본구조.md](docs/prd/00_공통기본구조.md) | 공통 기본 구조 PRD (테마, 아래 탭, 서버 통신, 토큰 저장, 폴더 규칙) |
| [CLAUDE.md](CLAUDE.md) | AI 작업 규칙 |
| [docs/figma/](docs/figma/) | 화면 디자인 |

## 앱 실행
```bash
cd app
flutter pub get
flutter run
```
- 에뮬레이터가 불안정하면 `-gpu swiftshader_indirect` 옵션으로 켭니다.
- 테스트: `flutter analyze` → `flutter test`

## 폴더 구조 (`app/lib`)
```
main.dart            앱 시작, Provider 연결, 테마 적용
core/                공통 설정·서버 통신
  api_config.dart      서버 주소, 더미 모드 스위치
  api_client.dart      공통 요청 함수, 오류 메시지
  app_theme.dart       색·글자 크기·테마
  token_storage.dart   토큰 저장·삭제
models/              데이터 클래스 (서버 JSON ↔ Dart)
views/               화면
  main/main_tab_screen.dart   아래 탭 5개
  common/coming_soon_view.dart "준비 중" 화면
features/            기능별 로직 (서비스·Provider)
  auth/auth_provider.dart     로그인 상태
  health/health_service.dart  서비스 예시 (서버 연결 확인)
```

## 새 화면을 만들 때 (예: 상품 상세)
1. 파일 위치
   - 화면: `views/detail/detail_screen.dart`
   - 데이터: `models/material_item.dart`
   - 서버 요청·더미: `features/detail/detail_service.dart`, 상태: `features/detail/detail_provider.dart`
2. **탭 화면**이면 `views/main/main_tab_screen.dart`의 `_tabs` 목록에서 해당 탭의 `screen`만 바꿔 끼웁니다.
   ```dart
   _Tab(label: '홈', ..., screen: ComingSoonView(title: '홈')),   // 전
   _Tab(label: '홈', ..., screen: HomeScreen()),                  // 후
   ```
3. 화면 안에서 색 코드(`Color(0xFF...)`)나 글자 크기 숫자를 직접 쓰지 않습니다.
   ```dart
   final theme = Theme.of(context);
   Text('제목', style: theme.textTheme.titleLarge);        // 22, 굵게
   Text('소제목', style: theme.textTheme.titleMedium);     // 17, 굵게
   Text('본문', style: theme.textTheme.bodyMedium);        // 14
   Text('작은 글자', style: theme.textTheme.bodySmall);    // 12
   Icon(Icons.eco, color: theme.colorScheme.primary);     // #10B981
   ```

## 서버 요청 만들기
서비스는 [health_service.dart](app/lib/features/health/health_service.dart)를 따라 만듭니다.
```dart
class DetailService {
  DetailService({ApiClient? client, bool? useDummy})
    : _client = client ?? ApiClient(),
      _useDummy = useDummy ?? ApiConfig.useDummy;

  final ApiClient _client;
  final bool _useDummy;

  // 서버가 돌려줄 JSON과 같은 모양
  static const Map<String, dynamic> dummyResponse = {'id': 1, 'title': '철제 선반'};

  Future<MaterialItem> fetch(int id) async {
    final json = _useDummy ? dummyResponse : await _client.get('/items/$id/');
    return MaterialItem.fromJson(json);
  }
}
```
- 서버 주소는 `ApiConfig.baseUrl` 한 곳에만 있습니다. 주소는 `/api/v1` 뒤 부분만 씁니다.
- **더미 모드**: 서버가 완성되기 전에는 `ApiConfig.useDummy = true`이고, 각 서비스가 더미 데이터를 돌려줍니다. 서버가 준비되면 `false`로 바꿉니다. `ApiClient`에는 더미를 넣지 않습니다.
- 로그인 토큰은 `ApiClient`가 저장소에서 읽어 `Authorization: Bearer ...`로 자동으로 붙입니다.
- 실패하면 `ApiException`이 나오고, `e.message`는 화면에 그대로 보여 줄 한국어 문장입니다.
  ```dart
  try {
    item = await service.fetch(id);
  } on ApiException catch (e) {
    error = e.message; // 예: "서버에 연결할 수 없습니다."
  }
  ```

## 로그인 정보
```dart
final auth = context.watch<AuthProvider>();
auth.isLoggedIn;   // 로그인했는지
auth.isCompany;    // 기업 회원인지 (판매 등록은 기업 회원만)
auth.name;         // 이름

await context.read<AuthProvider>().login(        // 로그인 API 성공 후
  accessToken: ..., refreshToken: ..., memberType: MemberType.company, name: ...);
await context.read<AuthProvider>().logout();     // 토큰 삭제
```
- 토큰은 `core/token_storage.dart`에서만 저장·삭제합니다. (안드로이드 Keystore / iOS Keychain에 암호화)

## 작업 규칙
- 기능별 브랜치(`feature/기능이름`)에서 작업하고 PR로 main에 합칩니다. main에 직접 올리지 않습니다.
- 커밋 메시지: `[기능] 내용` (예: `[홈] 2단계: 레이아웃`)
- 단계마다 실행 → 소스 확인 → 테스트 → 커밋 후 다음 단계로 갑니다.
- 비밀번호·API 키는 코드에 쓰지 않습니다. (서버는 `backend/.env`)
- 패키지는 꼭 필요한 것만 씁니다. (`provider`, `http`, `flutter_secure_storage`)
