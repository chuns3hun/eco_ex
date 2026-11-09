import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/app_colors.dart';
import 'features/auth/auth_provider.dart';
import 'views/login/login_screen.dart';

void main() {
  runApp(
    // AuthProvider를 앱 전체에 연결한다. 어느 화면에서든
    // context.read / context.watch<AuthProvider>()로 꺼내 쓸 수 있다.
    ChangeNotifierProvider(
      create: (_) => AuthProvider(),
      child: const EcoExApp(),
    ),
  );
}

class EcoExApp extends StatelessWidget {
  const EcoExApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '에코엑스',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
        ),
        scaffoldBackgroundColor: AppColors.background,
      ),
      home: const LoginScreen(),
    );
  }
}
