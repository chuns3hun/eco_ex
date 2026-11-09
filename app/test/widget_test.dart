import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/main.dart';

void main() {
  testWidgets('로그인 화면이 보이고, 토글로 회원 종류가 바뀐다', (tester) async {
    await tester.pumpWidget(const EcoExApp());

    expect(find.text('Login'), findsOneWidget);
    expect(find.text('개인 회원 이메일'), findsOneWidget);
    expect(find.text('개인 회원 비밀번호'), findsOneWidget);
    expect(find.text('로그인'), findsOneWidget);
    expect(find.text('회원가입'), findsOneWidget);

    await tester.tap(find.text('기업 회원'));
    await tester.pumpAndSettle();

    expect(find.text('기업 회원 이메일'), findsOneWidget);
    expect(find.text('기업 회원 비밀번호'), findsOneWidget);
    expect(find.text('개인 회원 이메일'), findsNothing);
  });

  testWidgets('회원가입 버튼이 하단 시스템 영역 위에 여백을 두고 보인다', (tester) async {
    // 일반 안드로이드 폰 크기 (412 x 915), 하단 내비게이션 바 48
    tester.view.devicePixelRatio = 2.625;
    tester.view.physicalSize = const Size(412 * 2.625, 915 * 2.625);
    tester.view.padding = const FakeViewPadding(bottom: 48 * 2.625);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const EcoExApp());

    final buttonBottom = tester
        .getBottomLeft(find.ancestor(
          of: find.text('회원가입'),
          matching: find.byType(SizedBox),
        ).first)
        .dy;

    // 화면 아래 - 시스템 영역(48) - 버튼 아래 여백(40) 보다 위에 있어야 한다.
    expect(buttonBottom, lessThanOrEqualTo(915 - 48 - 40));
  });
}
