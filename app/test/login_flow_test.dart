import 'package:app/core/app_theme.dart';
import 'package:app/features/auth/auth_provider.dart';
import 'package:app/features/login/dummy_account_store.dart';
import 'package:app/features/login/login_service.dart';
import 'package:app/models/login_texts.dart';
import 'package:app/models/member_type.dart';
import 'package:app/views/login/login_screen.dart';
import 'package:app/views/main/main_tab_screen.dart';
import 'package:app/views/sell/sell_screen.dart';
import 'package:app/views/signup/signup_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// 로그인 화면 → 버튼 → 결과까지 화면에서 확인하는 테스트 (로그인 PRD 9장)
void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    DummyAccountStore.reset();
  });

  late AuthProvider auth;

  Future<void> openLogin(
    WidgetTester tester, {
    Duration delay = Duration.zero,
    MemberType initialMemberType = MemberType.individual,
    String initialEmail = '',
  }) async {
    auth = AuthProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
          theme: AppTheme.light,
          home: LoginScreen(
            loginService: LoginService(useDummy: true, dummyDelay: delay),
            initialMemberType: initialMemberType,
            initialEmail: initialEmail,
          ),
        ),
      ),
    );
  }

  Finder email() => find.byKey(const Key('login_email'));
  Finder password() => find.byKey(const Key('login_password'));
  Finder loginButton() => find.widgetWithText(FilledButton, '로그인');

  testWidgets('회원가입을 마치고 오면 가입한 탭과 이메일이 채워져 있다', (tester) async {
    await openLogin(
      tester,
      initialMemberType: MemberType.company,
      initialEmail: 'company@ecoex.com',
    );

    expect(
      tester.widget<TextField>(email()).controller!.text,
      'company@ecoex.com',
    );
    expect(tester.widget<TextField>(email()).decoration!.hintText, '기업 회원 이메일');

    // 비밀번호만 넣으면 바로 로그인된다
    await tester.enterText(password(), 'test1234');
    await tester.tap(loginButton());
    await tester.pumpAndSettle();
    expect(auth.isCompany, isTrue);
  });

  Future<void> typeAndLogin(WidgetTester tester, String mail, String pw) async {
    await tester.enterText(email(), mail);
    await tester.enterText(password(), pw);
    await tester.tap(loginButton());
    await tester.pumpAndSettle();
  }

  testWidgets('빈 칸으로 누르면 빈 칸 문구', (tester) async {
    await openLogin(tester);

    await tester.tap(loginButton());
    await tester.pumpAndSettle();

    expect(find.text(LoginTexts.emptyFields), findsOneWidget);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('개인 계정: 홈으로 이동하고, 등록 탭은 기업 회원 안내', (tester) async {
    await openLogin(tester);

    await typeAndLogin(tester, 'personal@ecoex.com', 'test1234');

    expect(find.byType(MainTabScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    expect(auth.name, '김에코');

    await tester.tap(find.text('등록'));
    await tester.pump();
    expect(find.text(MainTabScreen.companyOnlyMessage), findsOneWidget);
  });

  testWidgets('기업 계정: 기업 탭으로 로그인하면 등록 탭에서 판매 등록 화면이 열린다', (tester) async {
    await openLogin(tester);
    await tester.tap(find.text('기업 회원'));
    await tester.pumpAndSettle();

    await typeAndLogin(tester, 'company@ecoex.com', 'test1234');

    expect(find.byType(MainTabScreen), findsOneWidget);
    expect(auth.isCompany, isTrue);

    await tester.tap(find.text('등록'));
    await tester.pumpAndSettle();
    expect(find.byType(SellScreen), findsOneWidget);
    // 판매 등록 더미 응답의 판매자 번호로 쓴다 (판매 등록 PRD 10-18)
    expect(auth.memberId, 1);
  });

  testWidgets('로그인 후에는 뒤로 갈 화면이 없다 (로그인 화면으로 돌아오지 않음)', (tester) async {
    await openLogin(tester);

    await typeAndLogin(tester, 'personal@ecoex.com', 'test1234');

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    expect(navigator.canPop(), isFalse);
  });

  testWidgets('틀린 비밀번호: 로그인 문구, 이메일은 남고 비밀번호는 지워진다', (tester) async {
    await openLogin(tester);

    await typeAndLogin(tester, 'personal@ecoex.com', 'wrong');

    expect(find.text(LoginTexts.wrongCredentials), findsOneWidget);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(
      tester.widget<TextField>(email()).controller!.text,
      'personal@ecoex.com',
    );
    expect(tester.widget<TextField>(password()).controller!.text, isEmpty);
  });

  testWidgets('기업 계정으로 개인 탭에서 로그인하면 로그인 문구', (tester) async {
    await openLogin(tester);

    await typeAndLogin(tester, 'company@ecoex.com', 'test1234');

    expect(find.text(LoginTexts.wrongCredentials), findsOneWidget);
    expect(auth.isLoggedIn, isFalse);
  });

  testWidgets('탭을 바꾸면 오류 문구가 지워진다', (tester) async {
    await openLogin(tester);
    await tester.tap(loginButton());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login_error')), findsOneWidget);

    await tester.tap(find.text('기업 회원'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login_error')), findsNothing);
  });

  testWidgets('로그인 중에는 버튼에 로딩 표시가 나오고, 끝나면 홈으로 간다', (tester) async {
    await openLogin(tester, delay: const Duration(milliseconds: 500));
    await tester.enterText(email(), 'personal@ecoex.com');
    await tester.enterText(password(), 'test1234');

    await tester.tap(loginButton());
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('로그인'), findsNothing);

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.byType(MainTabScreen), findsOneWidget);
  });

  testWidgets('회원가입 버튼: 회원가입 화면이 열리고 뒤로 가면 로그인 화면', (tester) async {
    await openLogin(tester);

    await tester.tap(find.widgetWithText(FilledButton, '회원가입'));
    await tester.pumpAndSettle();

    expect(find.byType(SignupScreen), findsOneWidget);
    expect(find.text('다음 전시를 더 가볍게'), findsOneWidget); // 개인 탭

    // 폰의 뒤로 가기
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('기업 탭에서 회원가입을 누르면 회원가입도 기업 탭으로 열린다', (tester) async {
    await openLogin(tester);
    await tester.tap(find.text('기업 회원'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, '회원가입'));
    await tester.pumpAndSettle();

    expect(find.text('전시의 끝을, 새로운 시작으로'), findsOneWidget);
  });
}
