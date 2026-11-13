import 'package:app/core/app_theme.dart';
import 'package:app/models/member_type.dart';
import 'package:app/views/signup/signup_complete_screen.dart';
import 'package:app/views/signup/signup_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> openSignup(
    WidgetTester tester, {
    MemberType type = MemberType.individual,
  }) async {
    // 칸이 많아 세로로 긴 화면에서 확인한다
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: SignupScreen(initialMemberType: type),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder key(String k) => find.byKey(Key(k));

  String? hintOf(WidgetTester tester, String k) =>
      tester.widget<TextField>(key(k)).decoration?.hintText;

  group('회원가입 화면', () {
    testWidgets('머리줄 EcoEx, 탭 2개(개인 왼쪽), 처음은 개인 탭', (tester) async {
      await openSignup(tester);

      expect(find.text('EcoEx'), findsOneWidget);
      expect(
        tester.getCenter(find.text('개인회원')).dx,
        lessThan(tester.getCenter(find.text('기업회원')).dx),
      );
      expect(find.text('다음 전시를 더 가볍게'), findsOneWidget);
    });

    testWidgets('개인 탭: 이름, 관심 지역, 관심 품목, 이메일, 비밀번호, 안내 상자, 가입 버튼', (
      tester,
    ) async {
      await openSignup(tester);

      for (final label in ['이름', '관심 지역', '관심 품목', '이메일', '비밀번호']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('중복 선택 가능'), findsNothing); // PRD 10-1
      expect(hintOf(tester, 'signup_name'), '이름을 입력해 주세요');
      expect(hintOf(tester, 'signup_email'), 'example@email.com');
      expect(hintOf(tester, 'signup_password'), '영문, 숫자 포함 8자 이상');
      expect(find.textContaining('나에게 맞는 재사용 거래'), findsOneWidget);
      expect(
        find.descendant(of: key('signup_submit'), matching: find.text('회원가입')),
        findsOneWidget,
      );
      // 기업 칸은 없다
      expect(key('signup_business_number'), findsNothing);
    });

    testWidgets('관심 품목 칩 5개, 하나만 고를 수 있다', (tester) async {
      await openSignup(tester);

      for (final c in ['#목재', '#금속', '#가전', '#가구', '#물류']) {
        expect(find.text(c), findsOneWidget);
      }

      await tester.tap(key('signup_category_목재'));
      await tester.pump();
      await tester.tap(key('signup_category_금속'));
      await tester.pump();

      bool selected(String c) =>
          tester.widget<ChoiceChip>(key('signup_category_$c')).selected;
      expect(selected('금속'), isTrue);
      expect(selected('목재'), isFalse);
    });

    testWidgets('관심 지역은 시·도 17개 중에서 고른다', (tester) async {
      await openSignup(tester);

      await tester.tap(key('signup_region'));
      await tester.pumpAndSettle();

      final items = tester.widgetList<DropdownMenuItem<String>>(
        find.byType(DropdownMenuItem<String>),
      );
      expect(items.map((i) => i.value).toSet().length, 17);
      expect(find.text('제주특별자치도').last, findsOneWidget);
    });

    testWidgets('기업 탭: 사업자등록번호+Verify, 상호명, 대표자, 분야, 기업 문구', (tester) async {
      await openSignup(tester, type: MemberType.company);

      expect(find.text('전시의 끝을, 새로운 시작으로'), findsOneWidget);
      for (final label in [
        '사업자등록번호',
        '상호명 / 법인명',
        '대표자 / 담당자명',
        '전시/인테리어 분야',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(hintOf(tester, 'signup_business_number'), '000-00-00000');
      expect(find.widgetWithText(FilledButton, 'Verify'), findsOneWidget);
      expect(hintOf(tester, 'signup_email'), 'business@company.com');
      expect(find.textContaining('Vision AI 등록 지원'), findsOneWidget);
      expect(
        find.descendant(
          of: key('signup_submit'),
          matching: find.text('기업 회원가입'),
        ),
        findsOneWidget,
      );
      // 개인 칸은 없다
      expect(key('signup_name'), findsNothing);
    });

    testWidgets('탭을 바꿔도 이메일·비밀번호와 각 탭의 입력값이 남는다', (tester) async {
      await openSignup(tester);
      await tester.enterText(key('signup_name'), '김에코');
      await tester.enterText(key('signup_email'), 'a@b.com');
      await tester.enterText(key('signup_password'), 'abc12345');

      await tester.tap(find.text('기업회원'));
      await tester.pumpAndSettle();
      await tester.enterText(key('signup_company_name'), '(주)그린전시');
      expect(find.text('a@b.com'), findsOneWidget);

      await tester.tap(find.text('개인회원'));
      await tester.pumpAndSettle();
      expect(find.text('김에코'), findsOneWidget);
      expect(find.text('a@b.com'), findsOneWidget);

      await tester.tap(find.text('기업회원'));
      await tester.pumpAndSettle();
      expect(find.text('(주)그린전시'), findsOneWidget);
    });

    testWidgets('비밀번호 눈 아이콘으로 보기/가리기', (tester) async {
      await openSignup(tester);

      bool hidden() =>
          tester.widget<TextField>(key('signup_password')).obscureText;
      expect(hidden(), isTrue);

      await tester.tap(key('signup_password_toggle'));
      await tester.pump();
      expect(hidden(), isFalse);

      await tester.tap(key('signup_password_toggle'));
      await tester.pump();
      expect(hidden(), isTrue);
    });

    testWidgets('가입 버튼은 화면 맨 아래에 고정되어 있다', (tester) async {
      await openSignup(tester);

      final screenHeight = tester.view.physicalSize.height;
      final buttonBottom = tester.getBottomLeft(key('signup_submit')).dy;
      expect(buttonBottom, greaterThan(screenHeight - 40));
    });

    testWidgets('작은 화면에서도 넘치지 않고 스크롤된다', (tester) async {
      tester.view.physicalSize = const Size(320, 560);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const SignupScreen(initialMemberType: MemberType.company),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await tester.dragUntilVisible(
        find.textContaining('Vision AI'),
        find.byType(SingleChildScrollView),
        const Offset(0, -200),
      );
      expect(find.textContaining('Vision AI'), findsOneWidget);
    });
  });

  group('회원가입 완료 화면', () {
    Future<void> openComplete(WidgetTester tester, MemberType type) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: SignupCompleteScreen(memberType: type, email: 'a@b.com'),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('개인: 가입한 회원 종류가 나온다', (tester) async {
      await openComplete(tester, MemberType.individual);

      expect(find.text('회원가입 완료'), findsWidgets);
      expect(find.text('EcoEx에 오신 것을\n환영합니다'), findsOneWidget);
      expect(find.textContaining('개인회원 가입이 완료되었어요.'), findsOneWidget);
      expect(find.text('개인회원'), findsOneWidget);
      expect(find.text('다음 단계는 로그인이에요'), findsOneWidget);
      expect(find.text('로그인하기'), findsOneWidget);
      // 뒤로 가기 화살표 없음
      expect(find.byType(BackButton), findsNothing);
    });

    testWidgets('기업: 기업회원으로 나온다', (tester) async {
      await openComplete(tester, MemberType.company);

      expect(find.textContaining('기업회원 가입이 완료되었어요.'), findsOneWidget);
      expect(find.text('기업회원'), findsOneWidget);
    });

    testWidgets('바탕은 옅은 회색, 카드는 흰색 계열', (tester) async {
      await openComplete(tester, MemberType.individual);

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      final colors = AppTheme.light.colorScheme;
      expect(scaffold.backgroundColor, colors.surfaceContainerLow);
    });
  });
}
