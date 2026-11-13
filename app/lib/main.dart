import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/app_theme.dart';
import 'features/auth/auth_provider.dart';
import 'views/login/login_screen.dart';

void main() {
  runApp(const EcoExApp());
}

/// 앱 시작: Provider 연결, 테마 적용, 첫 화면은 로그인. (공통 PRD 3-e, 로그인 PRD 1장)
/// 로그인하면 로그인 화면이 아래 탭 화면(MainTabScreen)으로 바뀐다.
class EcoExApp extends StatelessWidget {
  const EcoExApp({super.key, this.authProvider});

  /// 테스트에서 회원 종류를 바꿔 넣을 때 쓴다. 앱에서는 비워 둔다.
  final AuthProvider? authProvider;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AuthProvider>(
      create: (_) => authProvider ?? AuthProvider(),
      child: MaterialApp(
        title: '에코엑스',
        debugShowCheckedModeBanner: false,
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
