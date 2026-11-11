import 'package:flutter/material.dart';

/// 앱 색과 글자 크기를 모아 둔 곳. (PRD 3-a)
/// 화면에서는 색 코드나 글자 크기 숫자를 직접 쓰지 않고
/// `Theme.of(context)`로 꺼내 쓴다.
class AppTheme {
  AppTheme._();

  /// 메인 색: 초록
  static const Color primary = Color(0xFF10B981);

  /// 글자 크기 (초안. 나중에 Figma 값으로 맞춘다)
  static const double titleSize = 22; // 제목
  static const double subtitleSize = 17; // 소제목
  static const double bodySize = 14; // 본문
  static const double smallSize = 12; // 작은 글자

  static ThemeData get light {
    // fromSeed는 색을 조금 바꾸므로 primary는 #10B981로 고정한다.
    final colorScheme = ColorScheme.fromSeed(seedColor: primary)
        .copyWith(primary: primary, onPrimary: Colors.white);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      textTheme: const TextTheme(
        titleLarge: TextStyle(fontSize: titleSize, fontWeight: FontWeight.bold),
        titleMedium: TextStyle(
          fontSize: subtitleSize,
          fontWeight: FontWeight.bold,
        ),
        bodyMedium: TextStyle(fontSize: bodySize),
        bodySmall: TextStyle(fontSize: smallSize),
      ),
      // 아래 탭: M3 기본 모양, 선택 표시만 초록 (PRD 9-9)
      navigationBarTheme: NavigationBarThemeData(
        indicatorColor: primary.withValues(alpha: 0.2),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? primary
                : colorScheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: smallSize,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.bold
                : FontWeight.normal,
            color: states.contains(WidgetState.selected)
                ? primary
                : colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
