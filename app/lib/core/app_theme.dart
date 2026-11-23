import 'package:flutter/material.dart';

/// 앱 색과 글자 크기를 모아 둔 곳. (PRD 3-a)
/// 화면에서는 색 코드나 글자 크기 숫자를 직접 쓰지 않고
/// `Theme.of(context)`로 꺼내 쓴다.
class AppTheme {
  AppTheme._();

  /// 메인 색: 초록
  static const Color primary = Color(0xFF10B981);

  /// 글자 크기 (화면에서는 textTheme으로 꺼내 쓴다)
  static const double titleSize = 22; // 제목
  static const double subtitleSize = 17; // 소제목
  static const double bodySize = 14; // 본문
  static const double smallSize = 12; // 작은 글자

  /// 버튼·입력 칸 모양 (로그인 Figma 기준)
  static const double radius = 12; // 모서리 둥글기
  static const double buttonHeight = 52; // 버튼 높이

  static ThemeData get light {
    // fromSeed는 색을 조금 바꾸므로 primary는 #10B981로 고정한다.
    final colorScheme = ColorScheme.fromSeed(seedColor: primary)
        .copyWith(primary: primary, onPrimary: Colors.white);
    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );
    OutlineInputBorder inputBorder(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: BorderSide(color: color),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      // 화면 바탕은 흰색 (Figma)
      scaffoldBackgroundColor: Colors.white,
      // 위쪽 앱바도 바탕과 같은 흰색.
      // 목록을 스크롤해도 초록빛이 덮이지 않게 그림자색(tint)과 높이를 없앤다.
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
      // 카드도 흰 바탕 (Figma: 흰 카드 + 옅은 테두리). 초록빛 덧칠은 없앤다.
      cardTheme: const CardThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      textTheme: const TextTheme(
        titleLarge: TextStyle(fontSize: titleSize, fontWeight: FontWeight.bold),
        titleMedium: TextStyle(
          fontSize: subtitleSize,
          fontWeight: FontWeight.bold,
        ),
        bodyMedium: TextStyle(fontSize: bodySize),
        bodySmall: TextStyle(fontSize: smallSize),
      ),
      // 초록 꽉 찬 버튼: 둥근 모서리, 굵은 흰 글자, 높이 고정 (너비는 화면에서 정한다)
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, buttonHeight),
          shape: rounded,
          textStyle: const TextStyle(
            fontSize: bodySize,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      // 입력 칸: 흰 바탕, 옅은 테두리, 둥근 모서리. 고르면 초록 테두리
      // 안내 글자는 보통 굵기의 회색 (로그인 화면만 굵은 검정으로 따로 지정)
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        hintStyle: TextStyle(
          fontSize: bodySize,
          color: colorScheme.onSurfaceVariant,
        ),
        border: inputBorder(colorScheme.outlineVariant),
        enabledBorder: inputBorder(colorScheme.outlineVariant),
        focusedBorder: inputBorder(primary),
        errorBorder: inputBorder(colorScheme.error),
        focusedErrorBorder: inputBorder(colorScheme.error),
      ),
      // 고르는 칩(ChoiceChip): 고른 칩은 초록 바탕 + 흰 글자 + 흰 체크
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: colorScheme.outlineVariant),
        color: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? primary
              : colorScheme.surfaceContainerLowest,
        ),
        checkmarkColor: Colors.white,
        labelStyle: TextStyle(
          fontSize: smallSize,
          fontWeight: FontWeight.bold,
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? Colors.white
                : colorScheme.onSurfaceVariant,
          ),
        ),
      ),
      // 알약 모양 탭(SegmentedButton): 고른 쪽 초록 바탕 + 흰 글자
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: const WidgetStatePropertyAll(StadiumBorder()),
          side: WidgetStatePropertyAll(
            BorderSide(color: colorScheme.outlineVariant),
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? primary
                : colorScheme.surfaceContainerLowest,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? Colors.white
                : colorScheme.onSurfaceVariant,
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: smallSize, fontWeight: FontWeight.bold),
          ),
        ),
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
