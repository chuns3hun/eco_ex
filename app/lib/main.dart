import 'package:flutter/material.dart';

import 'core/app_colors.dart';
import 'views/login/login_screen.dart';

void main() {
  runApp(const EcoExApp());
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
