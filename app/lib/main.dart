import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/app_theme.dart';
import 'features/auth/auth_provider.dart';
import 'views/main/main_tab_screen.dart';

void main() {
  runApp(const EcoExApp());
}

/// 앱 시작: Provider 연결, 테마 적용, 아래 탭 화면. (PRD 3-e)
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
        home: const MainTabScreen(),
      ),
    );
  }
}
