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
    // 임시 홈으로 이동
    expect(find.text('테스트전시님, 로그인되었습니다'), findsOneWidget);
    expect(find.text('회원 종류: 기업 회원'), findsOneWidget);
    expect(find.text('판매 등록'), findsOneWidget); // 기업 회원에게만 보이는 버튼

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

  group('판매 등록 화면 (1단계 레이아웃)', () {
    /// 가짜 서버로 로그인해서 임시 홈까지 간다.
    Future<void> loginAs(WidgetTester tester, String memberType) async {
      tester.view.devicePixelRatio = 2.625;
      tester.view.physicalSize = const Size(412 * 2.625, 915 * 2.625);
      addTearDown(tester.view.reset);

      ApiClient.client = MockClient(
        (_) async => jsonResponse({
          'access': 'A',
          'refresh': 'R',
          'member_type': memberType,
          'member_id': 1,
          'name': '테스트',
        }, 200),
      );

      await tester.pumpWidget(buildApp());
      if (memberType == 'company') {
        await tester.tap(find.text('기업 회원'));
        await tester.pumpAndSettle();
      }
      await enterLogin(tester, 'a@example.com', 'test1234');
    }

    testWidgets('개인 회원 임시 홈에는 판매 등록 버튼이 없다', (tester) async {
      await loginAs(tester, 'individual');
      expect(find.text('회원 종류: 개인 회원'), findsOneWidget);
      expect(find.text('판매 등록'), findsNothing);
    });

    testWidgets('기업 회원은 판매 등록 화면으로 들어가고, 탭에 따라 칸이 바뀐다', (tester) async {
      await loginAs(tester, 'company');
      await tester.tap(find.text('판매 등록'));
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
      await tester.tap(find.text('판매 등록'));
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
      expect(chipBorder('14:00~15:00'), primary); // 더미로 선택된 슬롯
      expect(chipBorder('09:00~10:00'), isNot(primary));

      await tester.tap(find.text('09:00~10:00'));
      await tester.pumpAndSettle();
      expect(chipBorder('09:00~10:00'), primary);
      expect(chipBorder('14:00~15:00'), primary); // 여러 개 선택 유지

      await tester.tap(find.text('14:00~15:00'));
      await tester.pumpAndSettle();
      expect(chipBorder('14:00~15:00'), isNot(primary));
    });

    testWidgets('키보드가 올라와도 판매 등록 화면이 넘치지 않는다', (tester) async {
      await loginAs(tester, 'company');
      await tester.tap(find.text('판매 등록'));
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
