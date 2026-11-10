import 'dart:convert';

import 'package:app/core/api_client.dart';
import 'package:app/features/auth/auth_provider.dart';
import 'package:app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

/// 실제 앱과 같이 AuthProvider로 감싼 앱
Widget buildApp() => ChangeNotifierProvider(
      create: (_) => AuthProvider(),
      child: const EcoExApp(),
    );

http.Response jsonResponse(Object body, int status) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json'},
    );

Future<void> enterLogin(WidgetTester tester, String email, String password) async {
  await tester.enterText(find.byType(TextField).at(0), email);
  await tester.enterText(find.byType(TextField).at(1), password);
  await tester.tap(find.text('로그인'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    // 테스트에서는 기기 저장소 대신 메모리 저장소를 쓴다.
    FlutterSecureStorage.setMockInitialValues({});
  });

  testWidgets('로그인 화면이 보이고, 토글로 회원 종류가 바뀐다', (tester) async {
    await tester.pumpWidget(buildApp());

    expect(find.text('Login'), findsOneWidget);
    expect(find.text('개인 회원 이메일'), findsOneWidget);
    expect(find.text('개인 회원 비밀번호'), findsOneWidget);

    await tester.tap(find.text('기업 회원'));
    await tester.pumpAndSettle();

    expect(find.text('기업 회원 이메일'), findsOneWidget);
    expect(find.text('개인 회원 이메일'), findsNothing);
  });

  testWidgets('회원가입 버튼이 하단 시스템 영역 위에 여백을 두고 보인다', (tester) async {
    // 일반 안드로이드 폰 크기 (412 x 915), 하단 내비게이션 바 48
    tester.view.devicePixelRatio = 2.625;
    tester.view.physicalSize = const Size(412 * 2.625, 915 * 2.625);
    tester.view.padding = const FakeViewPadding(bottom: 48 * 2.625);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(buildApp());

    final buttonBottom = tester
        .getBottomLeft(find.ancestor(
          of: find.text('회원가입'),
          matching: find.byType(SizedBox),
        ).first)
        .dy;
    expect(buttonBottom, lessThanOrEqualTo(915 - 48 - 40));
  });

  testWidgets('빈 칸으로 로그인하면 안내 메시지가 나온다', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.tap(find.text('로그인'));
    await tester.pump();
    expect(find.text('이메일과 비밀번호를 입력해 주세요.'), findsOneWidget);
  });

  testWidgets('기업 회원 로그인 성공 → 임시 홈 → 내 정보 확인 → 로그아웃', (tester) async {
    Map<String, dynamic>? sentLoginBody;
    String? sentAuthHeader;

    ApiClient.client = MockClient((request) async {
      if (request.url.path.endsWith('/auth/login/')) {
        sentLoginBody = jsonDecode(request.body) as Map<String, dynamic>;
        return jsonResponse({
          'access': 'ACCESS_TOKEN',
          'refresh': 'REFRESH_TOKEN',
          'member_type': 'company',
          'member_id': 1,
          'name': '테스트전시',
        }, 200);
      }
      if (request.url.path.endsWith('/auth/me/')) {
        sentAuthHeader = request.headers['Authorization'];
        return jsonResponse({
          'member_type': 'company',
          'company_id': 1,
          'company_name': '테스트전시',
          'business_number': '1234567890',
          'manager_name': '홍길동',
          'industry': null,
          'email': 'company@example.com',
        }, 200);
      }
      return http.Response('not found', 404);
    });

    await tester.pumpWidget(buildApp());
    await tester.tap(find.text('기업 회원'));
    await tester.pumpAndSettle();
    await enterLogin(tester, 'company@example.com', 'test1234');

    // 서버로 보낸 값
    expect(sentLoginBody, {
      'member_type': 'company',
      'email': 'company@example.com',
      'password': 'test1234',
    });
    // 임시 홈으로 이동
    expect(find.text('테스트전시님, 로그인되었습니다'), findsOneWidget);
    expect(find.text('회원 종류: 기업 회원'), findsOneWidget);

    // 토큰이 저장되었는지
    const storage = FlutterSecureStorage();
    expect(await storage.read(key: 'access_token'), 'ACCESS_TOKEN');
    expect(await storage.read(key: 'refresh_token'), 'REFRESH_TOKEN');

    // 내 정보 확인: 저장된 토큰을 Authorization 헤더로 보낸다.
    await tester.tap(find.text('내 정보 확인'));
    await tester.pumpAndSettle();
    expect(sentAuthHeader, 'Bearer ACCESS_TOKEN');
    expect(find.textContaining('이메일: company@example.com'), findsOneWidget);

    // 로그아웃: 토큰을 지우고 로그인 화면으로
    await tester.tap(find.text('로그아웃'));
    await tester.pumpAndSettle();
    expect(find.text('Login'), findsOneWidget);
    expect(await storage.read(key: 'access_token'), isNull);
  });

  testWidgets('비밀번호가 틀리면 서버 메시지를 보여 주고 화면에 남는다', (tester) async {
    ApiClient.client = MockClient((request) async => jsonResponse(
          {'detail': '이메일 또는 비밀번호가 올바르지 않습니다.'},
          401,
        ));

    await tester.pumpWidget(buildApp());
    await enterLogin(tester, 'test@example.com', 'wrong');

    expect(find.text('이메일 또는 비밀번호가 올바르지 않습니다.'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });

  group('회원가입 화면 (1단계 레이아웃)', () {
    Future<void> openSignup(WidgetTester tester) async {
      // 일반 안드로이드 폰 크기 (412 x 915)
      tester.view.devicePixelRatio = 2.625;
      tester.view.physicalSize = const Size(412 * 2.625, 915 * 2.625);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildApp());
      await tester.tap(find.text('회원가입'));
      await tester.pumpAndSettle();
    }

    testWidgets('로그인 화면의 회원가입 버튼으로 개인 회원가입 화면이 열린다', (tester) async {
      await openSignup(tester);

      expect(find.text('다음 전시를 더 가볍게'), findsOneWidget);
      for (final label in ['이름', '관심 지역', '관심 품목', '이메일', '비밀번호']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      // 관심 품목은 자재 카테고리 5개
      for (final c in ['#목재', '#금속', '#가전', '#가구', '#물류']) {
        expect(find.text(c), findsOneWidget, reason: c);
      }
    });

    testWidgets('관심 품목은 하나만 선택되고, 다시 누르면 해제된다', (tester) async {
      await openSignup(tester);

      // 선택된 칩에만 체크 아이콘이 붙는다.
      Finder checkIn(String label) => find.descendant(
            of: find.ancestor(of: find.text(label), matching: find.byType(Row)).first,
            matching: find.byIcon(Icons.check),
          );

      expect(checkIn('#가구'), findsOneWidget); // 처음 더미 선택값

      await tester.tap(find.text('#목재'));
      await tester.pumpAndSettle();
      expect(checkIn('#목재'), findsOneWidget);
      expect(checkIn('#가구'), findsNothing);
      expect(find.byIcon(Icons.check), findsOneWidget); // 전체에서 하나만

      await tester.tap(find.text('#목재'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check), findsNothing); // 해제
    });

    testWidgets('기업 회원 탭으로 바꾸면 기업 입력칸이 보인다', (tester) async {
      await openSignup(tester);
      await tester.tap(find.text('기업 회원'));
      await tester.pumpAndSettle();

      expect(find.text('전시의 끝을, 새로운 시작으로'), findsOneWidget);
      for (final label in [
        '사업자등록번호', '상호명 / 법인명', '대표자 / 담당자명', '전시·인테리어 분야',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('확인'), findsOneWidget);
      expect(find.text('기업 회원가입'), findsOneWidget);
    });

    testWidgets('기업 탭에서 회원가입을 열면 기업 회원 탭으로 시작한다', (tester) async {
      tester.view.devicePixelRatio = 2.625;
      tester.view.physicalSize = const Size(412 * 2.625, 915 * 2.625);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildApp());
      await tester.tap(find.text('기업 회원'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('회원가입'));
      await tester.pumpAndSettle();

      expect(find.text('전시의 끝을, 새로운 시작으로'), findsOneWidget);
    });

    testWidgets('가입 버튼 → 가입 완료 화면 → 로그인하기 → 로그인 화면', (tester) async {
      await openSignup(tester);
      await tester.tap(find.widgetWithText(FilledButton, '회원가입'));
      await tester.pumpAndSettle();

      expect(find.text('EcoEx에 오신 것을\n환영합니다'), findsOneWidget);
      expect(find.text('개인 회원'), findsOneWidget);

      await tester.tap(find.text('로그인하기'));
      await tester.pumpAndSettle();
      expect(find.text('Login'), findsOneWidget);
    });
  });

  testWidgets('서버에 연결하지 못하면 안내 메시지를 보여 준다', (tester) async {
    ApiClient.client = MockClient((request) async {
      throw http.ClientException('Connection refused');
    });

    await tester.pumpWidget(buildApp());
    await enterLogin(tester, 'test@example.com', 'test1234');

    expect(find.text('서버에 연결할 수 없습니다. 서버가 켜져 있는지 확인해 주세요.'),
        findsOneWidget);
  });
}
