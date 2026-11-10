import 'package:flutter/material.dart';

/// 앱 공통 색. Figma 캡처에서 눈으로 맞춘 값이라
/// Figma의 정확한 색 코드(hex)를 받으면 여기만 고치면 된다.
class AppColors {
  static const Color primary = Color(0xFF16B57A); // 에코엑스 초록
  static const Color background = Colors.white;
  static const Color surface = Color(0xFFF5F6F8); // 회원가입 화면 배경(연회색)
  static const Color primaryLight = Color(0xFFE8F7F0); // 안내 상자·아이콘 배경(연초록)
  static const Color border = Color(0xFFE3E6EA); // 입력칸·토글 테두리
  static const Color textPrimary = Color(0xFF111111);
  static const Color textSecondary = Color(0xFF8A9099);
}
