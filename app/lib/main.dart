import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/api_client.dart';
import 'core/app_theme.dart';
import 'features/auth/auth_provider.dart';
import 'models/login_texts.dart';
import 'views/login/login_screen.dart';

void main() {
  runApp(const EcoExApp());
}

/// 앱 시작: Provider 연결, 테마 적용, 첫 화면은 로그인. (공통 PRD 3-e, 로그인 PRD 1장)
/// 로그인하면 로그인 화면이 아래 탭 화면(MainTabScreen)으로 바뀐다.
class EcoExApp extends StatefulWidget {
  const EcoExApp({super.key, this.authProvider});

  /// 테스트에서 회원 종류를 바꿔 넣을 때 쓴다. 앱에서는 비워 둔다.
  final AuthProvider? authProvider;

  @override
  State<EcoExApp> createState() => _EcoExAppState();
}

class _EcoExAppState extends State<EcoExApp> {
  late final AuthProvider _auth = widget.authProvider ?? AuthProvider();

  /// 어느 화면에 있든 로그인 화면으로 보내고 안내를 띄우려고 앱 전체에 하나씩 둔다.
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  /// 동시에 여러 요청이 401이어도 한 번만 처리한다.
  bool _expiring = false;

  @override
  void initState() {
    super.initState();
    ApiClient.onSessionExpired = _onSessionExpired;
  }

  @override
  void dispose() {
    if (ApiClient.onSessionExpired == _onSessionExpired) {
      ApiClient.onSessionExpired = null;
    }
    super.dispose();
  }

  /// 로그인 만료(앱-서버 연동 PRD 15): 토큰을 지우고 로그인 화면으로, 안내는 한 번만.
  Future<void> _onSessionExpired() async {
    if (_expiring || !_auth.isLoggedIn) return;
    _expiring = true;
    await _auth.logout();
    _navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
    _messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text(LoginTexts.sessionExpired)));
    _expiring = false;
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AuthProvider>.value(
      value: _auth,
      child: MaterialApp(
        title: '에코엑스',
        debugShowCheckedModeBanner: false,
        navigatorKey: _navigatorKey,
        scaffoldMessengerKey: _messengerKey,
        theme: AppTheme.light,
        // 날짜·시각 고르기 창 등 Flutter 기본 글자를 한국어로 (판매 등록 PRD 10-16)
        locale: const Locale('ko', 'KR'),
        supportedLocales: const [Locale('ko', 'KR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const LoginScreen(),
      ),
    );
  }
}
