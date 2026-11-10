import 'dart:convert';

import 'package:app/core/api_client.dart';
import 'package:app/core/formatters.dart';
import 'package:app/features/auth/auth_provider.dart';
import 'package:app/main.dart';
import 'package:app/models/picked_photo.dart';
import 'package:app/views/home/home_widgets.dart';
import 'package:app/views/sell/sell_screen.dart';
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

Future<void> enterLogin(
  WidgetTester tester,
  String email,
  String password,
) async {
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
        .getBottomLeft(
          find
              .ancestor(of: find.text('회원가입'), matching: find.byType(SizedBox))
              .first,
        )
        .dy;
    expect(buttonBottom, lessThanOrEqualTo(915 - 48 - 40));
  });

  group('키보드가 올라와도 화면이 넘치지 않는다', () {
    // 여러 폰 크기(논리 픽셀)와 키보드 높이를 섞어서 확인한다.
    const screens = [
      Size(360, 640),
      Size(393, 852),
      Size(412, 915),
      Size(430, 932),
    ];
    const keyboards = [0.0, 260.0, 301.0, 333.5, 380.0];
    const dpr = 2.625;

    Future<void> setScreen(
      WidgetTester tester,
      Size size,
      double keyboard,
    ) async {
      tester.view.devicePixelRatio = dpr;
      tester.view.physicalSize = size * dpr;
      tester.view.padding = const FakeViewPadding(
        top: 24 * dpr,
        bottom: 48 * dpr,
      );
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard * dpr);
      await tester.pumpAndSettle();
    }

    testWidgets('로그인 화면', (tester) async {
      addTearDown(tester.view.reset);
      await tester.pumpWidget(buildApp());
      for (final size in screens) {
        for (final keyboard in keyboards) {
          await setScreen(tester, size, keyboard);
          expect(
            tester.takeException(),
            isNull,
            reason: '$size, 키보드 $keyboard',
          );
        }
      }
    });

    testWidgets('회원가입 화면 (개인·기업)', (tester) async {
      addTearDown(tester.view.reset);
      await tester.pumpWidget(buildApp());
      await tester.tap(find.text('회원가입'));
      await tester.pumpAndSettle();
      for (final tab in ['개인 회원', '기업 회원']) {
        await setScreen(tester, const Size(412, 915), 0);
        await tester.tap(find.text(tab));
        for (final size in screens) {
          for (final keyboard in keyboards) {
            await setScreen(tester, size, keyboard);
            expect(
              tester.takeException(),
              isNull,
              reason: '$tab $size, 키보드 $keyboard',
            );
          }
        }
      }
    });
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
    // 로그인 후에는 새 홈(아래 탭 화면)으로 이동
    // (이 테스트의 가짜 서버는 자재 목록을 주지 않으므로, 항상 보이는 검색창으로 확인)
    expect(find.text('자재명 검색'), findsOneWidget);
    expect(find.text('마이페이지'), findsOneWidget);

    // 마이페이지 탭: 임시로 예전 임시 홈 내용(인사말, 내 정보 확인, 로그아웃)
    await tester.tap(find.text('마이페이지'));
    await tester.pumpAndSettle();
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
    ApiClient.client = MockClient(
      (request) async =>
          jsonResponse({'detail': '이메일 또는 비밀번호가 올바르지 않습니다.'}, 401),
    );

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
        of: find
            .ancestor(of: find.text(label), matching: find.byType(Row))
            .first,
        matching: find.byIcon(Icons.check),
      );

      expect(find.byIcon(Icons.check), findsNothing); // 처음에는 아무것도 선택 안 됨

      await tester.ensureVisible(find.text('#목재'));
      await tester.tap(find.text('#목재'));
      await tester.pumpAndSettle();
      expect(checkIn('#목재'), findsOneWidget);

      await tester.tap(find.text('#가구'));
      await tester.pumpAndSettle();
      expect(checkIn('#가구'), findsOneWidget);
      expect(checkIn('#목재'), findsNothing);
      expect(find.byIcon(Icons.check), findsOneWidget); // 전체에서 하나만

      await tester.tap(find.text('#가구'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check), findsNothing); // 해제
    });

    testWidgets('기업 회원 탭으로 바꾸면 기업 입력칸이 보인다', (tester) async {
      await openSignup(tester);
      await tester.tap(find.text('기업 회원'));
      await tester.pumpAndSettle();

      expect(find.text('전시의 끝을, 새로운 시작으로'), findsOneWidget);
      for (final label in [
        '사업자등록번호',
        '상호명 / 법인명',
        '대표자 / 담당자명',
        '전시·인테리어 분야',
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
  });

  group('회원가입 (3단계: 검사·서버 연결)', () {
    Future<void> openSignup(WidgetTester tester, {bool company = false}) async {
      tester.view.devicePixelRatio = 2.625;
      tester.view.physicalSize = const Size(412 * 2.625, 915 * 2.625);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildApp());
      await tester.tap(find.text('회원가입'));
      await tester.pumpAndSettle();
      if (company) {
        await tester.tap(find.text('기업 회원'));
        await tester.pumpAndSettle();
      }
    }

    /// 안내 문구(hint)로 입력칸을 찾아 글자를 넣는다.
    Future<void> fill(WidgetTester tester, String hint, String text) async {
      final field = find.widgetWithText(TextFormField, hint);
      await tester.ensureVisible(field);
      await tester.enterText(field, text);
      await tester.pump();
    }

    Future<void> submit(WidgetTester tester, String buttonText) async {
      await tester.tap(find.widgetWithText(FilledButton, buttonText));
      await tester.pumpAndSettle();
    }

    for (final company in [false, true]) {
      final button = company ? '기업 회원가입' : '회원가입';
      testWidgets('안내 메시지가 떠 있어도 아래 "$button" 버튼을 가리지 않는다', (tester) async {
        await openSignup(tester, company: company);
        await submit(tester, button);
        expect(find.text('입력한 내용을 확인해 주세요.'), findsOneWidget);

        // 실제로 보이는 안내 상자(Material)의 아래 끝이 버튼 위쪽보다 위에 있어야 한다.
        final snackBottom = tester
            .getBottomLeft(
              find
                  .descendant(
                    of: find.byType(SnackBar),
                    matching: find.byType(Material),
                  )
                  .first,
            )
            .dy;
        final buttonTop = tester
            .getTopLeft(find.widgetWithText(FilledButton, button))
            .dy;
        expect(snackBottom, lessThanOrEqualTo(buttonTop));
      });
    }

    testWidgets('빈 칸·잘못된 형식이면 서버에 보내지 않고 칸마다 안내한다', (tester) async {
      var called = false;
      ApiClient.client = MockClient((_) async {
        called = true;
        return jsonResponse({}, 201);
      });

      await openSignup(tester);
      await fill(tester, 'example@email.com', 'not-an-email');
      await fill(tester, '영문, 숫자 포함 8자 이상', 'abcdefgh'); // 숫자 없음
      await submit(tester, '회원가입');

      expect(called, isFalse);
      expect(find.text('입력한 내용을 확인해 주세요.'), findsOneWidget);
      expect(find.text('이름을 입력해 주세요.'), findsOneWidget);
      expect(find.text('올바른 이메일 형식이 아닙니다.'), findsOneWidget);
      expect(find.text('영문과 숫자를 포함해 8자 이상 입력해 주세요.'), findsOneWidget);
    });

    testWidgets('사업자번호 확인 버튼은 형식만 검사하고 하이픈을 정리한다', (tester) async {
      await openSignup(tester, company: true);

      await fill(tester, '000-00-00000', '12345');
      await tester.tap(find.text('확인'));
      await tester.pump();
      expect(find.text('숫자 10자리로 입력해 주세요.'), findsOneWidget);

      await fill(tester, '000-00-00000', '1234567890');
      await tester.tap(find.text('확인'));
      await tester.pump();
      expect(find.text('123-45-67890'), findsOneWidget);
      expect(find.text('형식이 올바릅니다. (국세청 진위 확인은 준비 중)'), findsOneWidget);
    });

    testWidgets('개인 가입 성공 → 완료 화면 → 로그인 화면에 탭·이메일이 채워진다', (tester) async {
      Map<String, dynamic>? sent;
      String? path;
      ApiClient.client = MockClient((request) async {
        path = request.url.path;
        sent = jsonDecode(request.body) as Map<String, dynamic>;
        return jsonResponse(
          {'individual_id': 9, ...sent!}..remove('password'),
          201,
        );
      });

      await openSignup(tester);
      await fill(tester, '이름을 입력해 주세요', '김에코');
      await tester.ensureVisible(find.text('#가구'));
      await tester.tap(find.text('#가구'));
      await fill(tester, 'example@email.com', 'new_person@example.com');
      await fill(tester, '영문, 숫자 포함 8자 이상', 'abcd1234');
      await submit(tester, '회원가입');

      expect(path, '/api/v1/auth/individual/signup/');
      // 관심 지역은 고르지 않았으므로 보내지 않는다.
      expect(sent, {
        'name': '김에코',
        'interest_category': '가구',
        'email': 'new_person@example.com',
        'password': 'abcd1234',
      });
      expect(find.text('EcoEx에 오신 것을\n환영합니다'), findsOneWidget);

      await tester.tap(find.text('로그인하기'));
      await tester.pumpAndSettle();
      expect(find.text('Login'), findsOneWidget);
      expect(find.text('new_person@example.com'), findsOneWidget); // 이메일 채워짐
      expect(find.text('개인 회원 비밀번호'), findsOneWidget); // 개인 탭
    });

    testWidgets('기업 가입 성공: 사업자번호는 숫자만 보내고, 로그인은 기업 탭으로', (tester) async {
      Map<String, dynamic>? sent;
      String? path;
      ApiClient.client = MockClient((request) async {
        path = request.url.path;
        sent = jsonDecode(request.body) as Map<String, dynamic>;
        return jsonResponse({'company_id': 9}, 201);
      });

      await openSignup(tester, company: true);
      await fill(tester, '000-00-00000', '123-45-67890');
      await fill(tester, '사업자등록증에 등록된 상호명', '새전시');
      await fill(tester, '담당자 이름을 입력해 주세요', '박담당');
      await fill(tester, 'business@company.com', 'new_company@example.com');
      await fill(tester, '영문, 숫자 포함 8자 이상', 'abcd1234');
      await submit(tester, '기업 회원가입');

      expect(path, '/api/v1/auth/company/signup/');
      expect(sent, {
        'business_number': '1234567890',
        'company_name': '새전시',
        'manager_name': '박담당',
        'email': 'new_company@example.com',
        'password': 'abcd1234',
      });

      await tester.tap(find.text('로그인하기'));
      await tester.pumpAndSettle();
      expect(find.text('new_company@example.com'), findsOneWidget);
      expect(find.text('기업 회원 비밀번호'), findsOneWidget); // 기업 탭
    });

    testWidgets('이미 가입된 이메일이면 쉬운 한국어로 알려 주고 화면에 남는다', (tester) async {
      // 실제 서버가 돌려주는 모양 그대로
      ApiClient.client = MockClient(
        (_) async => jsonResponse({
          'email': ['이 email(을)를 가진 individual member이(가) 이미 존재합니다.'],
        }, 400),
      );

      await openSignup(tester);
      await fill(tester, '이름을 입력해 주세요', '테스트');
      await fill(tester, 'example@email.com', 'test@example.com');
      await fill(tester, '영문, 숫자 포함 8자 이상', 'abcd1234');
      await submit(tester, '회원가입');

      expect(find.text('이미 가입된 이메일입니다.'), findsOneWidget);
      expect(find.text('다음 전시를 더 가볍게'), findsOneWidget);
    });

    testWidgets('기업: 서버 문구와 상관없이 칸 이름으로 중복을 판단한다', (tester) async {
      // 서버 문구를 일부러 다르게 넣어도 칸 이름(business_number, email)만 보고 판단해야 한다.
      ApiClient.client = MockClient(
        (_) async => jsonResponse({
          'business_number': ['duplicate'],
          'email': ['duplicate'],
        }, 400),
      );

      await openSignup(tester, company: true);
      await fill(tester, '000-00-00000', '1234567890');
      await fill(tester, '사업자등록증에 등록된 상호명', '새전시');
      await fill(tester, '담당자 이름을 입력해 주세요', '박담당');
      await fill(tester, 'business@company.com', 'company@example.com');
      await fill(tester, '영문, 숫자 포함 8자 이상', 'abcd1234');
      await submit(tester, '기업 회원가입');

      expect(find.text('이미 가입된 사업자등록번호와 이메일입니다.'), findsOneWidget);
    });
  });

  group('판매 등록 화면', () {
    /// 가짜 서버로 로그인해서 임시 홈까지 간다.
    /// onOther: 로그인이 아닌 요청(자재 등록, 수거 슬롯 등록)에 대한 가짜 응답
    Future<void> loginAs(
      WidgetTester tester,
      String memberType, {
      Future<http.Response> Function(http.Request request)? onOther,
    }) async {
      tester.view.devicePixelRatio = 2.625;
      tester.view.physicalSize = const Size(412 * 2.625, 915 * 2.625);
      addTearDown(tester.view.reset);

      ApiClient.client = MockClient((request) async {
        if (request.url.path.endsWith('/auth/login/')) {
          return jsonResponse({
            'access': 'A',
            'refresh': 'R',
            'member_type': memberType,
            'member_id': 1,
            'name': '테스트',
          }, 200);
        }
        if (onOther != null) return onOther(request);
        return http.Response('not found', 404);
      });

      await tester.pumpWidget(buildApp());
      if (memberType == 'company') {
        await tester.tap(find.text('기업 회원'));
        await tester.pumpAndSettle();
      }
      await enterLogin(tester, 'a@example.com', 'test1234');
    }

    testWidgets('개인 회원이 아래 "등록" 탭을 누르면 안내만 하고 판매 등록 화면은 열리지 않는다', (
      tester,
    ) async {
      await loginAs(tester, 'individual');
      await tester.tap(find.text('등록'));
      await tester.pumpAndSettle();
      expect(find.text('판매 등록은 기업 회원만 할 수 있어요.'), findsOneWidget);
      expect(find.text('판매 상품 등록'), findsNothing);
    });

    testWidgets('기업 회원은 판매 등록 화면으로 들어가고, 탭에 따라 칸이 바뀐다', (tester) async {
      await loginAs(tester, 'company');
      await tester.tap(find.text('등록'));
      await tester.pumpAndSettle();

      expect(find.text('판매 상품 등록'), findsOneWidget);
      expect(find.text('Vision AI 이미지 업로드'), findsOneWidget);
      expect(find.text('AI 분석 준비 중'), findsOneWidget);

      // 전시 소품(타임세일): "판매가 / 시작가" 칸, 타임세일 칸 열림
      expect(find.text('판매가 / 시작가'), findsOneWidget);
      expect(find.text('판매가 (고정가)'), findsNothing);
      TextFormField field(String label) => tester.widget<TextFormField>(
        find
            .descendant(
              of: find
                  .ancestor(of: find.text(label), matching: find.byType(Column))
                  .first,
              matching: find.byType(TextFormField),
            )
            .first,
      );
      expect(field('최저 가격').enabled, isTrue);

      // 위쪽 "판매가 / 시작가"를 바꾸면 타임세일 카드의 "시작 가격"도 같은 값이 된다.
      await tester.enterText(
        find.descendant(
          of: find
              .ancestor(
                of: find.text('판매가 / 시작가'),
                matching: find.byType(Column),
              )
              .first,
          matching: find.byType(TextFormField),
        ),
        '123000',
      );
      await tester.pump();
      expect(field('시작 가격').controller!.text, '123000');

      // 전시 자재(정가): 판매가(고정가) 칸, 타임세일 칸 막힘
      await tester.tap(find.text('전시 자재'));
      await tester.pumpAndSettle();
      expect(find.text('판매가 (고정가)'), findsOneWidget);
      expect(find.text('판매가 / 시작가'), findsNothing);
      expect(field('시작 가격').enabled, isFalse);
      expect(find.text('설정 불가'), findsOneWidget);
      expect(find.text('최저 가격'), findsNothing); // Figma처럼 두 칸만
      expect(find.text('전시 자재는 고정가 상품으로 타임세일을 사용할 수 없어요.'), findsOneWidget);
    });

    testWidgets('수거 시간 슬롯은 여러 개 고르고 다시 누르면 해제된다', (tester) async {
      await loginAs(tester, 'company');
      await tester.tap(find.text('등록'));
      await tester.pumpAndSettle();

      Color chipBorder(String label) {
        final box = tester.widget<AnimatedContainer>(
          find
              .ancestor(
                of: find.text(label),
                matching: find.byType(AnimatedContainer),
              )
              .first,
        );
        return ((box.decoration as BoxDecoration).border as Border).top.color;
      }

      const primary = Color(0xFF16B57A);
      await tester.ensureVisible(find.text('09:00~10:00'));
      expect(chipBorder('14:00~15:00'), isNot(primary)); // 처음에는 아무것도 선택 안 됨
      expect(chipBorder('09:00~10:00'), isNot(primary));

      await tester.tap(find.text('09:00~10:00'));
      await tester.tap(find.text('14:00~15:00'));
      await tester.pumpAndSettle();
      expect(chipBorder('09:00~10:00'), primary);
      expect(chipBorder('14:00~15:00'), primary); // 여러 개 선택 유지

      await tester.tap(find.text('14:00~15:00'));
      await tester.pumpAndSettle();
      expect(chipBorder('14:00~15:00'), isNot(primary));
    });

    testWidgets('키보드가 올라와도 판매 등록 화면이 넘치지 않는다', (tester) async {
      await loginAs(tester, 'company');
      await tester.tap(find.text('등록'));
      await tester.pumpAndSettle();
      for (final tab in ['전시 소품', '전시 자재']) {
        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.pumpAndSettle();
        await tester.tap(find.text(tab));
        for (final size in const [Size(360, 640), Size(412, 915)]) {
          for (final keyboard in const [0.0, 301.0, 380.0]) {
            tester.view.physicalSize = size * 2.625;
            tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 2.625);
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: '$tab $size $keyboard',
            );
          }
        }
      }
    });

    // ───────── 3단계: 입력 검사·등록 ─────────

    // 1×1 PNG (진짜 이미지 데이터)
    final pngBytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
    );

    setUp(() {
      SellScreen.testPhotoPicker = (_) async =>
          PickedPhoto(fileName: 'truss.png', bytes: pngBytes);
    });
    tearDown(() => SellScreen.testPhotoPicker = null);

    Future<void> openSell(
      WidgetTester tester, {
      Future<http.Response> Function(http.Request request)? onOther,
    }) async {
      await loginAs(tester, 'company', onOther: onOther);
      await tester.tap(find.text('등록'));
      await tester.pumpAndSettle();
    }

    /// 칸 제목(label)으로 입력칸을 찾아 글자를 넣는다.
    Future<void> fillLabeled(
      WidgetTester tester,
      String label,
      String text,
    ) async {
      final field = find
          .descendant(
            of: find
                .ancestor(of: find.text(label), matching: find.byType(Column))
                .first,
            matching: find.byType(TextFormField),
          )
          .first;
      await tester.ensureVisible(field);
      await tester.enterText(field, text);
      await tester.pump();
    }

    /// 달력(과 시계)에서 기본값 그대로 "확인"을 누른다. (기본값: 내일, 18:00)
    Future<void> pickDefaultDate(
      WidgetTester tester,
      String hint, {
      bool withTime = false,
    }) async {
      final field = find.widgetWithText(TextFormField, hint);
      await tester.ensureVisible(field);
      await tester.tap(field);
      await tester.pumpAndSettle();
      await tester.tap(find.text('확인'));
      await tester.pumpAndSettle();
      if (withTime) {
        await tester.tap(find.text('확인'));
        await tester.pumpAndSettle();
      }
    }

    Future<void> tapText(WidgetTester tester, String text) async {
      await tester.ensureVisible(find.text(text).first);
      await tester.tap(find.text(text).first);
      await tester.pumpAndSettle();
    }

    /// 사진·상품명·수량·중량·카테고리·수거 장소·날짜·슬롯 2개를 채운다.
    Future<void> fillCommon(
      WidgetTester tester, {
      required String category,
    }) async {
      await tapText(tester, '0 / 1'); // 사진 추가 → 가짜 사진
      await fillLabeled(tester, '상품명', '알루미늄 트러스');
      await fillLabeled(tester, '수량', '12');
      await fillLabeled(tester, '중량(kg)', '84.5');
      await tapText(tester, '#$category');
      await fillLabeled(tester, '수거 장소', 'KINTEX 제2전시장 4홀');
      await pickDefaultDate(tester, '수거 날짜를 골라 주세요');
      await tapText(tester, '14:00~15:00');
      await tapText(tester, '15:00~16:00');
    }

    Map<String, dynamic> materialJson(String saleType) => {
      'material_id': 7,
      'name': '알루미늄 트러스',
      'category': '금속',
      'condition_grade': null,
      'sale_type': saleType,
      'quantity': 12,
      'weight_kg': '84.50',
      'origin_price': null,
      'price': saleType == 'FIXED' ? 726000 : null,
      'current_price': saleType == 'FIXED' ? 726000 : 160000,
      'photo_url': 'http://10.0.2.2:8000/media/materials/a.png',
      'pickup_location': 'KINTEX 제2전시장 4홀',
      'seller': {'company_id': 1, 'company_name': '테스트'},
      'timesale': saleType == 'FIXED'
          ? null
          : {
              'start_price': 160000,
              'min_price': 88000,
              'drop_per_hour': 10000,
              'start_at': '2026-11-10T10:00:00+09:00',
              'deadline': '2026-11-11T18:00:00+09:00',
              'is_ended': false,
            },
    };

    /// 보낸 pickup_times를 그대로 슬롯으로 돌려주는 가짜 응답
    http.Response slotsResponse(http.Request request) {
      final times = (jsonDecode(request.body)['pickup_times'] as List)
          .cast<String>();
      return jsonResponse([
        for (var i = 0; i < times.length; i++)
          {'pickup_id': i + 1, 'pickup_time': times[i], 'is_reserved': false},
      ], 201);
    }

    testWidgets('빈 칸으로 등록하면 서버에 보내지 않고 칸마다 안내한다', (tester) async {
      var called = false;
      await openSell(
        tester,
        onOther: (request) async {
          if (request.method == 'POST') called = true; // 홈의 목록 GET은 세지 않는다
          return jsonResponse({}, 201);
        },
      );

      await tester.tap(find.text('상품 등록하기'));
      await tester.pumpAndSettle();

      expect(called, isFalse);
      expect(find.text('입력한 내용을 확인해 주세요.'), findsOneWidget);
      for (final message in [
        '사진을 1장 올려 주세요.',
        '카테고리를 골라 주세요.',
        '마감 일시를 골라 주세요.',
        '수거 장소를 입력해 주세요.',
        '수거 날짜를 골라 주세요.',
        '수거 시간을 1개 이상 골라 주세요.',
      ]) {
        expect(find.text(message), findsOneWidget, reason: message);
      }
    });

    testWidgets('사진을 불러오다 오류가 나면 안내하고 화면은 그대로다', (tester) async {
      SellScreen.testPhotoPicker = (_) async =>
          throw Exception('camera_access_denied');
      await openSell(tester);
      await tapText(tester, '0 / 1');

      expect(find.text('사진을 불러오지 못했어요. 다시 시도해 주세요.'), findsOneWidget);
      expect(find.text('0 / 1'), findsOneWidget); // 사진은 그대로 없음
      expect(tester.takeException(), isNull);
    });

    testWidgets('안내 메시지가 떠 있어도 아래 등록 버튼을 가리지 않는다', (tester) async {
      await openSell(tester);
      await tester.tap(find.text('상품 등록하기'));
      await tester.pumpAndSettle();
      expect(find.text('입력한 내용을 확인해 주세요.'), findsOneWidget);

      // SnackBar 위젯은 바깥 여백까지 포함하므로, 실제로 보이는 상자(Material)의 아래 끝을 잰다.
      final snackBottom = tester
          .getBottomLeft(
            find
                .descendant(
                  of: find.byType(SnackBar),
                  matching: find.byType(Material),
                )
                .first,
          )
          .dy;
      final buttonTop = tester
          .getTopLeft(find.widgetWithText(FilledButton, '상품 등록하기'))
          .dy;
      expect(snackBottom, lessThanOrEqualTo(buttonTop));
    });

    testWidgets('시간당 하락폭이 (시작가 − 최저가)보다 크면 막는다', (tester) async {
      await openSell(tester);
      await fillLabeled(tester, '판매가 / 시작가', '100000');
      await fillLabeled(tester, '최저 가격', '80000');
      await fillLabeled(tester, '시간당 가격 하락폭', '20001'); // 차이는 20000
      await tester.tap(find.text('상품 등록하기'));
      await tester.pumpAndSettle();
      expect(find.text('(시작가 − 최저가) 이하로'), findsOneWidget);

      // 딱 차이만큼은 허용
      await fillLabeled(tester, '시간당 가격 하락폭', '20000');
      await tester.tap(find.text('상품 등록하기'));
      await tester.pumpAndSettle();
      expect(find.text('(시작가 − 최저가) 이하로'), findsNothing);
    });

    testWidgets('최저 가격이 시작가보다 크면 막는다', (tester) async {
      await openSell(tester);
      await fillLabeled(tester, '판매가 / 시작가', '50000');
      await fillLabeled(tester, '최저 가격', '90000');
      await tester.tap(find.text('상품 등록하기'));
      await tester.pumpAndSettle();
      expect(find.text('시작가 이하로'), findsOneWidget);
    });

    testWidgets('정가 자재 등록: 사진+필드를 multipart로 보내고, 슬롯 등록 후 완료 화면', (
      tester,
    ) async {
      String? materialBody;
      String? contentType;
      List<String>? sentTimes;

      await openSell(
        tester,
        onOther: (request) async {
          if (request.method == 'POST' &&
              request.url.path.endsWith('/materials/')) {
            materialBody = utf8.decode(request.bodyBytes, allowMalformed: true);
            contentType = request.headers['content-type'];
            return jsonResponse(materialJson('FIXED'), 201);
          }
          if (request.url.path.endsWith('/materials/7/pickup-slots/')) {
            sentTimes = (jsonDecode(request.body)['pickup_times'] as List)
                .cast<String>();
            return slotsResponse(request);
          }
          return http.Response('not found', 404);
        },
      );

      await tapText(tester, '전시 자재');
      await fillCommon(tester, category: '금속');
      await fillLabeled(tester, '판매가 (고정가)', '726000');
      await tapText(tester, '상품 등록하기');

      // ① 자재 등록: multipart + 사진 + 정가 필드 (타임세일 필드 없음)
      expect(contentType, startsWith('multipart/form-data'));
      // 한글 값은 http 패키지가 "content-type: text/plain; charset=utf-8" 줄을 붙여 보낸다.
      expect(
        materialBody,
        matches(
          RegExp(r'name="category"\r\n[^\r]*charset=utf-8[\s\S]*?\r\n\r\n금속'),
        ),
      );
      for (final part in [
        'name="sale_type"\r\n\r\nFIXED',
        'name="quantity"\r\n\r\n12',
        'name="weight_kg"\r\n\r\n84.5',
        'name="price"\r\n\r\n726000',
        'name="photo"; filename="truss.png"',
      ]) {
        expect(materialBody, contains(part), reason: part);
      }
      expect(materialBody, isNot(contains('name="start_price"')));
      expect(materialBody, isNot(contains('name="origin_price"'))); // 원가 비움

      // ② 수거 슬롯: 한국 시각(+09:00) 14시, 15시
      expect(sentTimes, hasLength(2));
      expect(sentTimes![0], endsWith('T14:00:00+09:00'));
      expect(sentTimes![1], endsWith('T15:00:00+09:00'));

      // 완료 화면
      expect(find.text('자재가 등록되었어요'), findsOneWidget);
      expect(find.text('등급 분석 전'), findsOneWidget);
      expect(find.text('726,000원'), findsOneWidget);
      expect(find.text('14:00~15:00'), findsOneWidget);
      expect(find.text('15:00~16:00'), findsOneWidget);

      // 체크 아이콘이 머리말(AppBar) 아래로 충분히 떨어져 있다.
      final appBarBottom = tester.getBottomLeft(find.byType(AppBar)).dy;
      final checkTop = tester
          .getTopLeft(find.byKey(const ValueKey('sell-complete-check')))
          .dy;
      expect(checkTop - appBarBottom, greaterThanOrEqualTo(40));

      await tapText(tester, '홈으로');
      expect(find.text('자재명 검색'), findsOneWidget); // 새 홈 (아래 탭 화면)
    });

    testWidgets('타임세일 소품 등록: 시작가·최저가·하락폭과 +09:00 시각을 보낸다', (tester) async {
      String? materialBody;
      await openSell(
        tester,
        onOther: (request) async {
          if (request.method == 'POST' &&
              request.url.path.endsWith('/materials/')) {
            materialBody = utf8.decode(request.bodyBytes, allowMalformed: true);
            return jsonResponse(materialJson('TIMESALE'), 201);
          }
          // 홈의 목록 GET 같은 다른 요청에는 슬롯 응답을 만들지 않는다.
          if (!request.url.path.endsWith('/pickup-slots/')) {
            return http.Response('not found', 404);
          }
          return slotsResponse(request);
        },
      );

      await fillCommon(tester, category: '가구');
      await fillLabeled(tester, '판매가 / 시작가', '160000');
      await fillLabeled(tester, '최저 가격', '88000');
      await fillLabeled(tester, '시간당 가격 하락폭', '10000');
      await pickDefaultDate(tester, '마감 일시를 골라 주세요', withTime: true);
      await tapText(tester, '상품 등록하기');

      for (final part in [
        'name="sale_type"\r\n\r\nTIMESALE',
        'name="start_price"\r\n\r\n160000',
        'name="min_price"\r\n\r\n88000',
        'name="drop_per_hour"\r\n\r\n10000',
      ]) {
        expect(materialBody, contains(part), reason: part);
      }
      expect(
        materialBody,
        matches(
          RegExp(
            r'name="start_at"\r\n\r\n\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\+09:00',
          ),
        ),
      );
      expect(
        materialBody,
        matches(
          RegExp(r'name="deadline"\r\n\r\n\d{4}-\d\d-\d\dT18:00:00\+09:00'),
        ),
      );
      expect(materialBody, isNot(contains('name="price"')));

      expect(find.text('시작가'), findsOneWidget);
      expect(find.text('최저판매가'), findsOneWidget);
      expect(find.text('160,000원'), findsOneWidget);
      expect(find.text('88,000원'), findsOneWidget);
    });

    testWidgets('수거 슬롯만 실패하면 자재는 다시 만들지 않고 슬롯만 다시 등록한다', (tester) async {
      var materialPosts = 0;
      var slotPosts = 0;
      await openSell(
        tester,
        onOther: (request) async {
          if (request.method == 'POST' &&
              request.url.path.endsWith('/materials/')) {
            materialPosts++;
            return jsonResponse(materialJson('FIXED'), 201);
          }
          // 홈의 목록 GET은 슬롯 등록이 아니므로 세지 않는다.
          if (!request.url.path.endsWith('/pickup-slots/')) {
            return http.Response('not found', 404);
          }
          slotPosts++;
          if (slotPosts == 1) {
            return jsonResponse({
              'pickup_times': ['이미 등록된 수거 시간입니다: 2026-11-11 14:00'],
            }, 400);
          }
          return slotsResponse(request);
        },
      );

      await tapText(tester, '전시 자재');
      await fillCommon(tester, category: '금속');
      await fillLabeled(tester, '판매가 (고정가)', '726000');
      await tapText(tester, '상품 등록하기');

      // 첫 시도: 자재는 등록, 슬롯 실패 → 위쪽 안내 상자(실패 이유 포함) + 버튼이 "수거 시간 다시 등록"으로
      expect(materialPosts, 1);
      expect(find.text('자재는 등록됐지만 수거 시간 등록에 실패했어요.'), findsOneWidget);
      expect(find.text('이미 등록된 수거 시간입니다: 2026-11-11 14:00'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing); // 아래 버튼을 가리지 않는다
      expect(find.text('수거 시간 다시 등록'), findsOneWidget);

      // 다시 등록: 자재 POST는 늘지 않고 슬롯만 다시 보낸다.
      await tapText(tester, '수거 시간 다시 등록');
      expect(materialPosts, 1);
      expect(slotPosts, 2);
      expect(find.text('자재가 등록되었어요'), findsOneWidget);
    });
  });

  group('앱 홈', () {
    // 테스트 안의 "지금"을 고정한다. (남은 시간 글자가 정확히 나오고, 타이머로 바꿔 볼 수 있게)
    var testNow = DateTime(2026, 11, 10, 14, 0, 0);
    setUp(() {
      testNow = DateTime(2026, 11, 10, 14, 0, 0);
      Formatters.nowForTest = () => testNow;
    });
    tearDown(() => Formatters.nowForTest = null);

    /// 서버 GET /materials/ 응답과 같은 모양의 자재 하나
    Map<String, dynamic> mat({
      required int id,
      required String name,
      required String category,
      required int current,
      String weight = '10.00',
      int quantity = 1,
      String? grade,
      int? origin,
      int? startPrice, // 있으면 타임세일
      Duration? left, // 타임세일 마감까지 남은 시간
      String? photo,
    }) {
      final timesale = startPrice != null;
      return {
        'material_id': id,
        'name': name,
        'category': category,
        'condition_grade': grade,
        'sale_type': timesale ? 'TIMESALE' : 'FIXED',
        'quantity': quantity,
        'weight_kg': weight,
        'origin_price': origin,
        'price': timesale ? null : current,
        'current_price': current,
        'photo_url': photo,
        'pickup_location': 'KINTEX 제1전시장 2홀',
        'seller': {'company_id': 1, 'company_name': '테스트전시'},
        'timesale': timesale
            ? {
                'start_price': startPrice,
                'min_price': 10000,
                'drop_per_hour': 1000,
                'start_at': Formatters.toServer(testNow),
                'deadline': Formatters.toServer(testNow.add(left!)),
                'is_ended': false,
              }
            : null,
      };
    }

    /// 실제 DB처럼: 등급 null 많음, 타임세일 남은 시간 24시간 미만·이상 섞임
    List<Map<String, dynamic>> sampleList() => [
      mat(
        id: 6,
        name: '화이트 라운지 체어 4개',
        category: '가구',
        current: 120000,
        quantity: 4,
        weight: '12.00',
        startPrice: 160000,
        left: const Duration(hours: 5, minutes: 12, seconds: 40),
      ),
      mat(
        id: 8,
        name: '테스트 원목 의자',
        category: '가구',
        current: 150000,
        weight: '5.00',
        startPrice: 150000,
        left: const Duration(days: 20, hours: 4),
      ),
      mat(
        id: 7,
        name: 'LED 스포트라이트',
        category: '가전',
        current: 85000,
        quantity: 12,
        weight: '6.00',
        grade: 'A',
        origin: 180000,
        startPrice: 120000,
        left: const Duration(minutes: 45, seconds: 12),
      ),
      mat(
        id: 5,
        name: '알루미늄 트러스 300각',
        category: '금속',
        current: 726000,
        quantity: 12,
        weight: '84.50',
        origin: 980000,
        photo: 'http://10.0.2.2:8000/media/materials/a.png',
      ),
      mat(
        id: 1,
        name: '원목 합판',
        category: '목재',
        current: 120000,
        quantity: 20,
        weight: '150.00',
        grade: 'B',
        origin: 300000,
      ),
      mat(
        id: 9,
        name: '플라스틱 팔레트',
        category: '물류',
        current: 45000,
        quantity: 30,
        weight: '300.00',
      ),
    ];

    /// 가짜 서버로 로그인해서 새 홈까지 간다.
    /// materials: GET /materials/ 를 부를 때마다 응답을 만드는 함수 (몇 번째 호출인지 받는다)
    Future<void> openHome(
      WidgetTester tester, {
      String memberType = 'company',
      Size size = const Size(412, 915),
      Future<http.Response> Function(int call)? materials,
    }) async {
      tester.view.devicePixelRatio = 2.625;
      tester.view.physicalSize = size * 2.625;
      tester.view.padding = const FakeViewPadding(
        top: 24 * 2.625,
        bottom: 48 * 2.625,
      );
      addTearDown(tester.view.reset);

      var calls = 0;
      ApiClient.client = MockClient((request) async {
        if (request.url.path.endsWith('/auth/login/')) {
          return jsonResponse({
            'access': 'A',
            'refresh': 'R',
            'member_type': memberType,
            'member_id': 1,
            'name': '테스트',
          }, 200);
        }
        if (request.method == 'GET' &&
            request.url.path.endsWith('/materials/')) {
          calls++;
          return materials != null
              ? materials(calls)
              : jsonResponse(sampleList(), 200);
        }
        return http.Response('not found', 404);
      });
      await tester.pumpWidget(buildApp());
      await enterLogin(tester, 'a@example.com', 'test1234');
      await tester.pumpAndSettle();
    }

    // ───────── 2단계: 글자 만드는 함수 ─────────

    test('남은 시간: 마감 / 24시간 미만 시:분:초 / 24시간 이상 D-n', () {
      final now = DateTime(2026, 11, 10, 14, 0, 0);
      String left(Duration d) => Formatters.remaining(now.add(d), now);

      expect(left(Duration.zero), '마감');
      expect(left(const Duration(seconds: -5)), '마감');
      expect(left(const Duration(seconds: 1)), '00:00:01');
      expect(left(const Duration(minutes: 45, seconds: 12)), '00:45:12');
      expect(
        left(const Duration(hours: 23, minutes: 59, seconds: 59)),
        '23:59:59',
      );
      expect(left(const Duration(hours: 24)), 'D-1');
      expect(left(const Duration(days: 1, hours: 23)), 'D-1'); // 하루 미만은 버림
      expect(left(const Duration(days: 20, hours: 4)), 'D-20');
    });

    test('취소선 가격: 원가 > 시작가(타임세일) > 없음', () {
      // 원가가 있고 더 비싸면 원가
      expect(
        Formatters.strikePrice(originPrice: 980000, currentPrice: 726000),
        980000,
      );
      // 원가가 지금 가격보다 싸거나 같으면 원가는 쓰지 않는다
      expect(
        Formatters.strikePrice(originPrice: 1, currentPrice: 0, startPrice: 1),
        1,
      );
      expect(
        Formatters.strikePrice(originPrice: 500, currentPrice: 500),
        isNull,
      );
      // 원가가 없는 타임세일: 가격이 내려갔으면 시작가
      expect(
        Formatters.strikePrice(
          originPrice: null,
          currentPrice: 120000,
          startPrice: 160000,
        ),
        160000,
      );
      // 아직 시작가 그대로면 없음
      expect(
        Formatters.strikePrice(
          originPrice: null,
          currentPrice: 150000,
          startPrice: 150000,
        ),
        isNull,
      );
      // 원가 없는 정가
      expect(
        Formatters.strikePrice(originPrice: null, currentPrice: 45000),
        isNull,
      );
    });

    test('무게·등급 글자', () {
      expect(Formatters.weightKg('84.50'), '84.5');
      expect(Formatters.weightKg('5.00'), '5');
      expect(Formatters.weightKg('12'), '12');
      expect(Formatters.gradeLabel(null), '등급 분석 전');
      expect(Formatters.gradeLabel('A'), 'A급');
    });

    testWidgets('Figma 구역이 보이고, 데이터가 없는 항목은 빠져 있다', (tester) async {
      await openHome(tester);

      for (final text in [
        '전시 자재', '고정가 자재', '전시장 소품', 'D-Day 타임세일', '자재 카테고리', '전체보기',
        '자재명 검색', // "부스 번호" 문구는 뺐다
        '목재', '금속', '가전', '가구', '물류',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
      expect(find.textContaining('부스 번호'), findsNothing);
      // 데이터가 없어 뺀 Figma 항목
      expect(find.textContaining('KINTEX 제1전시장'), findsNothing);
      expect(find.textContaining('검수 완료'), findsNothing);
      expect(find.byIcon(Icons.notifications_none), findsNothing);
    });

    testWidgets('정가·타임세일 카드: 등급 분석 전, 고정가 칩, 남은 시간(24시간 미만·이상)', (
      tester,
    ) async {
      await openHome(tester);

      expect(find.text('726,000원'), findsOneWidget);
      expect(find.text('980,000원'), findsOneWidget); // 취소선 가격
      expect(find.textContaining('등급 분석 전'), findsWidgets);
      expect(find.text('고정가'), findsWidgets);
      expect(find.text('05:12:40'), findsOneWidget); // 24시간 미만
      expect(find.text('D-20'), findsOneWidget); // 24시간 이상

      // 취소선 가격에는 줄이 그어져 있다.
      final strike = tester.widget<Text>(find.text('980,000원'));
      expect(strike.style!.decoration, TextDecoration.lineThrough);
    });

    testWidgets('구역은 옆으로 밀어 나머지 카드를 본다', (tester) async {
      await openHome(tester);
      // 가로 목록은 화면 밖 카드도 미리 만들어 두므로, "있는지"가 아니라 "어디 있는지"를 본다.
      double leftOf(String text) => tester.getTopLeft(find.text(text)).dx;
      expect(leftOf('플라스틱 팔레트'), greaterThan(412)); // 세 번째 카드는 처음에 화면 오른쪽 밖

      await tester.drag(find.text('알루미늄 트러스 300각'), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(leftOf('플라스틱 팔레트'), lessThan(412)); // 밀고 나면 화면 안
    });

    testWidgets('검색창·카테고리·지도·에코봇은 "준비 중" 안내', (tester) async {
      await openHome(tester);

      Future<void> expectMessage(Finder target, String message) async {
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pump();
        expect(find.text(message), findsOneWidget, reason: message);
        ScaffoldMessenger.of(tester.element(target)).hideCurrentSnackBar();
        await tester.pumpAndSettle();
      }

      await expectMessage(find.text('자재명 검색'), '검색 화면은 준비 중이에요.');
      // "물류"는 카드 배지에도 있으므로 맨 아래 카테고리 아이콘 줄 안에서만 찾는다.
      await expectMessage(
        find.descendant(
          of: find.byType(HomeCategoryShortcuts),
          matching: find.text('물류'),
        ),
        '검색 화면은 준비 중이에요.',
      );
      await expectMessage(find.text('지도'), '지도는 준비 중이에요.');
      await expectMessage(find.text('에코봇'), '에코봇은 준비 중이에요.');
    });

    testWidgets('마이페이지 탭과 홈 탭을 오간다', (tester) async {
      await openHome(tester);
      await tester.tap(find.text('마이페이지'));
      await tester.pumpAndSettle();
      expect(find.text('마이페이지 (임시)'), findsOneWidget);
      expect(find.text('로그아웃'), findsOneWidget);
      expect(find.text('판매 등록'), findsNothing); // 등록 탭으로 옮겼다

      await tester.tap(find.text('홈'));
      await tester.pumpAndSettle();
      expect(find.text('전시 자재'), findsOneWidget);
    });

    for (final size in const [Size(360, 640), Size(412, 915), Size(430, 932)]) {
      testWidgets('홈 화면이 넘치지 않는다 ($size)', (tester) async {
        await openHome(tester, size: size);
        expect(tester.takeException(), isNull);
        // 맨 아래(카테고리)까지 스크롤해도 넘치지 않는다.
        await tester.drag(find.text('전시장 소품'), const Offset(0, -600));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    // ───────── 3단계: 서버 목록 연결 ─────────

    testWidgets('목록을 정가·타임세일 구역으로 나누고, 서버 순서를 지킨다', (tester) async {
      await openHome(tester);

      List<String> namesIn(int row) => [
        for (final card in tester.widgetList<HomeMaterialCard>(
          find.descendant(
            of: find.byType(HomeCardRow).at(row),
            matching: find.byType(HomeMaterialCard),
          ),
        ))
          card.data.name,
      ];

      expect(namesIn(0), ['알루미늄 트러스 300각', '원목 합판', '플라스틱 팔레트']); // 정가
      expect(namesIn(1), ['화이트 라운지 체어 4개', '테스트 원목 의자', 'LED 스포트라이트']); // 타임세일
      expect(find.text('12개 · 84.5kg · 등급 분석 전'), findsOneWidget);
      expect(find.text('20개 · 150kg · B급'), findsOneWidget);
      expect(find.text('160,000원'), findsOneWidget); // 원가 없는 타임세일 → 시작가 취소선
    });

    testWidgets('1초 타이머로 남은 시간이 줄고, 지나면 "마감"으로 바뀐다', (tester) async {
      await openHome(tester);
      expect(find.text('00:45:12'), findsOneWidget);

      testNow = testNow.add(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 1)); // 타이머가 한 번 돈다
      expect(find.text('00:45:09'), findsOneWidget);
      expect(find.text('05:12:37'), findsOneWidget);

      testNow = testNow.add(
        const Duration(minutes: 45, seconds: 9),
      ); // LED 마감 시각
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('마감'), findsOneWidget);
      expect(find.text('D-20'), findsOneWidget); // 하루 넘게 남은 건 그대로
    });

    testWidgets('홈이 사라지면 1초 타이머도 멈춘다', (tester) async {
      await openHome(tester);
      // 화면을 통째로 바꿔 홈을 없앤다. 타이머가 남아 있으면 테스트 도구가
      // "A Timer is still pending" 오류로 이 테스트를 실패시킨다.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
    });

    testWidgets('사진은 photo_url로 보여 주고, 못 불러오면 회색 상자', (tester) async {
      await openHome(tester);
      final image = tester.widget<Image>(
        find.descendant(
          of: find.ancestor(
            of: find.text('알루미늄 트러스 300각'),
            matching: find.byType(HomeMaterialCard),
          ),
          matching: find.byType(Image),
        ),
      );
      expect(
        (image.image as NetworkImage).url,
        'http://10.0.2.2:8000/media/materials/a.png',
      );
      // 테스트 환경에서는 사진 요청이 실패한다 → 오류 없이 회색 상자
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byIcon(Icons.image_outlined), findsWidgets);
    });

    testWidgets('목록이 비면 안내하고, 카테고리 줄은 남는다', (tester) async {
      await openHome(tester, materials: (_) async => jsonResponse([], 200));
      expect(find.text('아직 판매 중인 자재가 없어요.'), findsOneWidget);
      expect(find.text('전시 자재'), findsNothing);
      expect(find.text('자재 카테고리'), findsOneWidget);
    });

    testWidgets('한 구역만 비면 그 구역에 안내', (tester) async {
      await openHome(
        tester,
        materials: (_) async => jsonResponse([
          for (final m in sampleList())
            if (m['sale_type'] == 'FIXED') m,
        ], 200),
      );
      expect(find.text('알루미늄 트러스 300각'), findsOneWidget);
      expect(find.text('판매 중인 전시장 소품이 없어요.'), findsOneWidget);
    });

    testWidgets('처음 불러오기에 실패하면 안내 → "다시 시도"로 다시 불러온다', (tester) async {
      await openHome(
        tester,
        materials: (call) async => call == 1
            ? jsonResponse({'detail': '서버 오류'}, 500)
            : jsonResponse(sampleList(), 200),
      );
      expect(find.text('자재 목록을 불러오지 못했어요.'), findsOneWidget);
      expect(find.text('서버 오류'), findsOneWidget);
      expect(find.text('전시 자재'), findsNothing);

      await tester.tap(find.text('다시 시도'));
      await tester.pumpAndSettle();
      expect(find.text('자재 목록을 불러오지 못했어요.'), findsNothing);
      expect(find.text('알루미늄 트러스 300각'), findsOneWidget);
    });

    testWidgets('서버에 연결하지 못해도 "다시 시도"가 나온다', (tester) async {
      await openHome(
        tester,
        materials: (_) async =>
            throw http.ClientException('Connection refused'),
      );
      expect(find.text('자재 목록을 불러오지 못했어요.'), findsOneWidget);
      expect(find.text('서버에 연결할 수 없습니다. 서버가 켜져 있는지 확인해 주세요.'), findsOneWidget);
      expect(find.text('다시 시도'), findsOneWidget);
    });

    Future<void> pullToRefresh(WidgetTester tester) async {
      await tester.fling(find.text('전시 자재'), const Offset(0, 400), 1000);
      await tester.pump(); // 새로고침 표시 시작
      await tester.pump(const Duration(seconds: 1)); // 새로고침 진행
      await tester.pumpAndSettle();
    }

    testWidgets('아래로 당기면 목록을 다시 받아 온다', (tester) async {
      await openHome(
        tester,
        // 두 번째 호출(새로고침)부터 새 자재가 맨 앞(최신)에 들어온다.
        materials: (call) async => jsonResponse([
          if (call >= 2)
            mat(id: 10, name: '새로 올라온 스툴', category: '가구', current: 30000),
          ...sampleList(),
        ], 200),
      );
      expect(find.text('새로 올라온 스툴'), findsNothing);

      await pullToRefresh(tester);
      expect(find.text('새로 올라온 스툴'), findsOneWidget);
    });

    testWidgets('새로고침이 실패하면 목록은 그대로 두고 안내만 한다', (tester) async {
      await openHome(
        tester,
        materials: (call) async => call == 1
            ? jsonResponse(sampleList(), 200)
            : jsonResponse({'detail': '잠시 후 다시 시도해 주세요.'}, 503),
      );
      await pullToRefresh(tester);

      expect(find.text('알루미늄 트러스 300각'), findsOneWidget); // 목록 유지
      expect(find.text('새로고침하지 못했어요. 잠시 후 다시 시도해 주세요.'), findsOneWidget);
    });
  });

  testWidgets('서버에 연결하지 못하면 안내 메시지를 보여 준다', (tester) async {
    ApiClient.client = MockClient((request) async {
      throw http.ClientException('Connection refused');
    });

    await tester.pumpWidget(buildApp());
    await enterLogin(tester, 'test@example.com', 'test1234');

    expect(find.text('서버에 연결할 수 없습니다. 서버가 켜져 있는지 확인해 주세요.'), findsOneWidget);
  });
}
