import 'package:app/core/api_client.dart';
import 'package:app/features/auth/auth_provider.dart';
import 'package:app/main.dart';
import 'package:app/models/login_texts.dart';
import 'package:app/models/member_type.dart';
import 'package:app/views/login/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> openApp(WidgetTester tester) async {
    await tester.pumpWidget(const EcoExApp());
    await tester.pumpAndSettle();
  }

  String? hintOf(WidgetTester tester, String key) =>
      tester.widget<TextField>(find.byKey(Key(key))).decoration?.hintText;

  testWidgets('앱을 켜면 로그인 화면이 먼저 나온다', (tester) async {
    await openApp(tester);

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets('탭 2개, 입력 칸 2개, 로그인·회원가입 버튼이 보인다', (tester) async {
    await openApp(tester);

    expect(find.text('개인 회원'), findsOneWidget);
    expect(find.text('기업 회원'), findsOneWidget);
    // Figma대로 개인 회원이 왼쪽
    expect(
      tester.getCenter(find.text('개인 회원')).dx,
      lessThan(tester.getCenter(find.text('기업 회원')).dx),
    );
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.widgetWithText(FilledButton, '로그인'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, '회원가입'), findsOneWidget);
  });

  testWidgets('처음에는 개인 회원 탭이 골라져 있다', (tester) async {
    await openApp(tester);

    final tabs = tester.widget<SegmentedButton<Object>>(
      find.byWidgetPredicate((w) => w is SegmentedButton),
    );
    expect(tabs.selected.single.toString(), contains('individual'));
    expect(hintOf(tester, 'login_email'), '개인 회원 이메일');
    expect(hintOf(tester, 'login_password'), '개인 회원 비밀번호');
  });

  testWidgets('기업 회원 탭을 누르면 안내 글자가 바뀌고, 입력한 이메일은 남는다', (tester) async {
    await openApp(tester);
    await tester.enterText(find.byKey(const Key('login_email')), 'a@b.com');

    await tester.tap(find.text('기업 회원'));
    await tester.pumpAndSettle();

    expect(hintOf(tester, 'login_email'), '기업 회원 이메일');
    expect(hintOf(tester, 'login_password'), '기업 회원 비밀번호');
    expect(find.text('a@b.com'), findsOneWidget);
  });

  testWidgets('비밀번호는 가려서 보여 주고, 입력 칸은 가운데 정렬', (tester) async {
    await openApp(tester);

    final password = tester.widget<TextField>(
      find.byKey(const Key('login_password')),
    );
    expect(password.obscureText, isTrue);
    expect(password.textAlign, TextAlign.center);
    // 로그인 Figma: 안내 글자는 굵은 검정 (테마 기본은 회색)
    final context = tester.element(find.byType(LoginScreen));
    final hint = password.decoration!.hintStyle!;
    expect(hint.fontWeight, FontWeight.bold);
    expect(hint.color, Theme.of(context).colorScheme.onSurface);
  });

  testWidgets('로그인 버튼은 입력 칸보다 좁고, 회원가입 버튼은 입력 칸과 같은 너비', (tester) async {
    await openApp(tester);

    final fieldWidth = tester
        .getSize(find.byKey(const Key('login_email')))
        .width;
    final loginWidth = tester
        .getSize(find.widgetWithText(FilledButton, '로그인'))
        .width;
    final signupWidth = tester
        .getSize(find.widgetWithText(FilledButton, '회원가입'))
        .width;

    expect(loginWidth, lessThan(fieldWidth));
    expect(signupWidth, fieldWidth);
  });

  testWidgets('바탕은 흰색이고, 회원가입 버튼은 로그인 버튼 바로 아래에 붙어 있다', (tester) async {
    await openApp(tester);

    final context = tester.element(find.byType(LoginScreen));
    expect(Theme.of(context).scaffoldBackgroundColor, Colors.white);

    final loginBottom = tester
        .getBottomLeft(find.widgetWithText(FilledButton, '로그인'))
        .dy;
    final signupTop = tester
        .getTopLeft(find.widgetWithText(FilledButton, '회원가입'))
        .dy;
    expect(signupTop - loginBottom, 48);
  });

  testWidgets('작은 화면에서도 넘치지 않고 스크롤된다', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await openApp(tester);

    expect(tester.takeException(), isNull);
    await tester.dragUntilVisible(
      find.text('회원가입'),
      find.byType(SingleChildScrollView),
      const Offset(0, -100),
    );
    expect(find.text('회원가입'), findsOneWidget);
  });

  testWidgets('로그인 만료(401)면 토큰을 지우고 로그인 화면으로, 안내는 한 번만', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    final auth = AuthProvider()
      ..setMember(memberType: MemberType.individual, memberId: 1, name: '김에코');
    await tester.pumpWidget(EcoExApp(authProvider: auth));
    await tester.pumpAndSettle();

    // 로그인 화면 위로 다른 화면이 열려 있는 상태
    Navigator.of(tester.element(find.byType(LoginScreen))).push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('다른 화면')),
      ),
    );
    await tester.pumpAndSettle();

    // 여러 요청이 동시에 401이어도
    ApiClient.onSessionExpired!();
    ApiClient.onSessionExpired!();
    await tester.pumpAndSettle();

    expect(auth.isLoggedIn, isFalse);
    expect(find.text('다른 화면'), findsNothing);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text(LoginTexts.sessionExpired), findsOneWidget);
  });
}
