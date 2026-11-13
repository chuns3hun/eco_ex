import 'package:app/core/app_theme.dart';
import 'package:app/features/auth/auth_provider.dart';
import 'package:app/features/login/dummy_account_store.dart';
import 'package:app/features/signup/signup_service.dart';
import 'package:app/models/member_type.dart';
import 'package:app/models/signup_texts.dart';
import 'package:app/views/login/login_screen.dart';
import 'package:app/views/main/main_tab_screen.dart';
import 'package:app/views/signup/signup_complete_screen.dart';
import 'package:app/views/signup/signup_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// 회원가입 화면 → 가입 → 완료 → 로그인까지 화면에서 확인 (회원가입 PRD 9장)
void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    DummyAccountStore.reset();
  });

  late AuthProvider auth;

  Future<void> openSignup(
    WidgetTester tester, {
    MemberType type = MemberType.individual,
    Duration delay = Duration.zero,
  }) async {
    // 칸이 많아 세로로 긴 화면에서 확인한다
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    auth = AuthProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
          theme: AppTheme.light,
          home: SignupScreen(
            initialMemberType: type,
            signupService: SignupService(useDummy: true, dummyDelay: delay),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder key(String k) => find.byKey(Key(k));

  String? errorOf(WidgetTester tester, String k) =>
      tester.widget<TextField>(key(k)).decoration?.errorText;

  Future<void> pickDropdown(WidgetTester tester, String k, String value) async {
    await tester.tap(key(k));
    await tester.pumpAndSettle();
    await tester.tap(find.text(value).last);
    await tester.pumpAndSettle();
  }

  Future<void> fillIndividual(WidgetTester tester, {String? email}) async {
    await tester.enterText(key('signup_name'), '새회원');
    await pickDropdown(tester, 'signup_region', '경기도');
    await tester.tap(key('signup_category_목재'));
    await tester.enterText(key('signup_email'), email ?? 'new@ecoex.com');
    await tester.enterText(key('signup_password'), 'abc12345');
    await tester.pump();
  }

  Future<void> fillCompany(WidgetTester tester) async {
    await tester.enterText(key('signup_business_number'), '987-65-43210');
    await tester.enterText(key('signup_company_name'), '(주)새전시');
    await tester.enterText(key('signup_manager_name'), '박대표');
    await pickDropdown(tester, 'signup_industry', '기타');
    await tester.enterText(key('signup_email'), 'newcompany@ecoex.com');
    await tester.enterText(key('signup_password'), 'abc12345');
    await tester.pump();
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.tap(key('signup_submit'));
    await tester.pumpAndSettle();
  }

  testWidgets('빈 칸으로 누르면 칸마다 안내가 나오고 완료 화면으로 가지 않는다', (tester) async {
    await openSignup(tester);

    await submit(tester);

    expect(errorOf(tester, 'signup_name'), SignupTexts.nameRequired);
    expect(find.text(SignupTexts.regionRequired), findsOneWidget);
    expect(find.text(SignupTexts.categoryRequired), findsOneWidget);
    expect(errorOf(tester, 'signup_email'), SignupTexts.emailRequired);
    expect(errorOf(tester, 'signup_password'), SignupTexts.passwordRequired);
    expect(find.byType(SignupCompleteScreen), findsNothing);
  });

  testWidgets('칸을 고치면 그 칸 안내만 사라진다', (tester) async {
    await openSignup(tester);
    await submit(tester);

    await tester.enterText(key('signup_name'), '김');
    await tester.pump();

    expect(errorOf(tester, 'signup_name'), isNull);
    expect(errorOf(tester, 'signup_email'), SignupTexts.emailRequired);
  });

  testWidgets('이메일 형식·비밀번호 규칙이 틀리면 그 칸 아래 안내', (tester) async {
    await openSignup(tester);
    await fillIndividual(tester, email: 'abc');
    await tester.enterText(key('signup_password'), 'abcdefgh');

    await submit(tester);

    expect(errorOf(tester, 'signup_email'), SignupTexts.emailInvalid);
    expect(errorOf(tester, 'signup_password'), SignupTexts.passwordInvalid);
  });

  testWidgets('이미 가입된 이메일: 이메일 칸 아래 안내', (tester) async {
    await openSignup(tester);
    await fillIndividual(tester, email: 'personal@ecoex.com');

    await submit(tester);

    expect(errorOf(tester, 'signup_email'), SignupTexts.emailDuplicated);
    expect(find.byType(SignupCompleteScreen), findsNothing);
  });

  testWidgets('Verify: 맞으면 초록 확인, 틀리면 빨간 안내', (tester) async {
    await openSignup(tester, type: MemberType.company);

    await tester.enterText(key('signup_business_number'), '123');
    await tester.tap(key('signup_verify'));
    await tester.pump();
    expect(
      errorOf(tester, 'signup_business_number'),
      SignupTexts.businessNumberInvalid,
    );

    await tester.enterText(key('signup_business_number'), '123-45-67890');
    await tester.tap(key('signup_verify'));
    await tester.pump();
    expect(errorOf(tester, 'signup_business_number'), isNull);
    expect(find.text(SignupTexts.businessNumberValid), findsOneWidget);
  });

  testWidgets('가입 중에는 버튼에 로딩 표시가 나온다', (tester) async {
    await openSignup(tester, delay: const Duration(milliseconds: 500));
    await fillIndividual(tester);

    await tester.tap(key('signup_submit'));
    await tester.pump();
    expect(
      find.descendant(
        of: key('signup_submit'),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.byType(SignupCompleteScreen), findsOneWidget);
  });

  testWidgets('개인 가입 → 완료 → 로그인하기: 탭·이메일이 채워지고 바로 로그인된다', (tester) async {
    await openSignup(tester);
    await fillIndividual(tester);

    await submit(tester);

    expect(find.byType(SignupCompleteScreen), findsOneWidget);
    expect(find.text('개인회원'), findsOneWidget);

    await tester.tap(key('signup_complete_login'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    final email = tester.widget<TextField>(key('login_email'));
    expect(email.controller!.text, 'new@ecoex.com');
    expect(email.decoration!.hintText, '개인 회원 이메일');
    // 뒤로 갈 화면이 없다 (가입 화면에 돌아가지 않음)
    expect(
      tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
      isFalse,
    );

    // 가입한 비밀번호로 로그인 (더미)
    await tester.enterText(key('login_password'), 'abc12345');
    await tester.tap(find.widgetWithText(FilledButton, '로그인'));
    await tester.pumpAndSettle();
    expect(find.byType(MainTabScreen), findsOneWidget);
    expect(auth.name, '새회원');
  });

  testWidgets('기업 가입 → 완료 화면에서 폰의 뒤로 가기 → 기업 탭 로그인 화면', (tester) async {
    await openSignup(tester, type: MemberType.company);
    await fillCompany(tester);

    await submit(tester);
    expect(find.text('기업회원'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    final email = tester.widget<TextField>(key('login_email'));
    expect(email.controller!.text, 'newcompany@ecoex.com');
    expect(email.decoration!.hintText, '기업 회원 이메일');
  });
}
