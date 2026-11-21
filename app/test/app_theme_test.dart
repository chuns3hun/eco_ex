import 'package:app/core/app_theme.dart';
import 'package:app/features/auth/auth_provider.dart';
import 'package:app/models/member_type.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppTheme', () {
    final theme = AppTheme.light;

    test('Material 3, 메인 색 #10B981', () {
      expect(theme.useMaterial3, isTrue);
      expect(theme.colorScheme.primary, const Color(0xFF10B981));
    });

    test('화면 바탕은 흰색', () {
      expect(theme.scaffoldBackgroundColor, Colors.white);
    });

    testWidgets('색을 주지 않은 카드는 흰색이고 초록빛 덧칠이 없다', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const Scaffold(body: Card(child: Text('카드'))),
        ),
      );
      final material = tester.widget<Material>(
        find
            .descendant(of: find.byType(Card), matching: find.byType(Material))
            .first,
      );

      expect(material.color, Colors.white);
      expect(material.surfaceTintColor, Colors.transparent);
    });

    testWidgets('앱바는 흰색이고, 목록을 스크롤해도 초록빛이 덮이지 않는다', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            appBar: AppBar(title: const Text('제목')),
            body: ListView(
              children: [for (var i = 0; i < 50; i++) Text('줄 $i')],
            ),
          ),
        ),
      );
      Material appBarMaterial() => tester.widget<Material>(
        find
            .descendant(
              of: find.byType(AppBar),
              matching: find.byType(Material),
            )
            .first,
      );

      expect(appBarMaterial().color, Colors.white);

      // 목록을 위로 밀어 앱바 밑으로 내용이 지나가게 한다
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(appBarMaterial().color, Colors.white);
      expect(appBarMaterial().elevation, 0);
      expect(appBarMaterial().surfaceTintColor, Colors.transparent);
    });

    test('글자 크기 22/17/14/12, 제목·소제목은 굵게', () {
      final t = theme.textTheme;
      expect(t.titleLarge?.fontSize, 22);
      expect(t.titleLarge?.fontWeight, FontWeight.bold);
      expect(t.titleMedium?.fontSize, 17);
      expect(t.titleMedium?.fontWeight, FontWeight.bold);
      expect(t.bodyMedium?.fontSize, 14);
      expect(t.bodySmall?.fontSize, 12);
    });

    test('버튼·입력 칸은 둥근 모서리 12, 버튼 높이 52', () {
      final button = theme.filledButtonTheme.style!;
      final shape = button.shape!.resolve({}) as RoundedRectangleBorder;
      expect(shape.borderRadius, BorderRadius.circular(12));
      expect(button.minimumSize!.resolve({})!.height, 52);

      final input = theme.inputDecorationTheme;
      final border = input.enabledBorder as OutlineInputBorder;
      expect(border.borderRadius, BorderRadius.circular(12));
      final focused = input.focusedBorder as OutlineInputBorder;
      expect(focused.borderSide.color, const Color(0xFF10B981));
    });

    test('알약 탭: 고른 쪽은 초록 바탕 + 흰 글자', () {
      final style = theme.segmentedButtonTheme.style!;
      const selected = {WidgetState.selected};
      expect(style.backgroundColor!.resolve(selected), const Color(0xFF10B981));
      expect(style.foregroundColor!.resolve(selected), Colors.white);
      expect(
        style.backgroundColor!.resolve({}),
        isNot(const Color(0xFF10B981)),
      );
    });

    test('입력 칸 안내 글자는 보통 굵기의 회색', () {
      final hint = theme.inputDecorationTheme.hintStyle!;
      expect(hint.fontWeight, isNot(FontWeight.bold));
      expect(hint.color, theme.colorScheme.onSurfaceVariant);
    });

    test('고르는 칩: 고른 칩은 초록 바탕 + 흰 글자 + 흰 체크', () {
      final chip = theme.chipTheme;
      const selected = {WidgetState.selected};
      expect(chip.color!.resolve(selected), const Color(0xFF10B981));
      expect(chip.color!.resolve({}), isNot(const Color(0xFF10B981)));
      expect(chip.checkmarkColor, Colors.white);
      final labelColor = chip.labelStyle!.color as WidgetStateColor;
      expect(labelColor.resolve(selected), Colors.white);
    });
  });

  group('AuthProvider', () {
    test('처음에는 로그인 정보가 없고 기업 회원이 아니다', () {
      final auth = AuthProvider();
      expect(auth.isLoggedIn, isFalse);
      expect(auth.isCompany, isFalse);
      expect(auth.memberType, isNull);
      expect(auth.name, isNull);
    });

    test('회원 정보를 넣으면 알림이 가고 종류를 알 수 있다', () {
      final auth = AuthProvider();
      var notified = 0;
      auth.addListener(() => notified++);

      auth.setMember(memberType: MemberType.company, name: '에코기업');

      expect(notified, 1);
      expect(auth.isCompany, isTrue);
      expect(auth.name, '에코기업');
      expect(MemberType.company.label, '기업 회원');
      expect(MemberType.individual.label, '개인 회원');
    });
  });
}
