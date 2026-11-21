import 'package:app/core/app_theme.dart';
import 'package:app/features/auth/auth_provider.dart';
import 'package:app/features/order/dummy_order_store.dart';
import 'package:app/features/sell/dummy_material_store.dart';
import 'package:app/models/member_type.dart';
import 'package:app/models/mypage_texts.dart';
import 'package:app/models/order_item.dart';
import 'package:app/views/home/home_screen.dart';
import 'package:app/views/main/main_tab_screen.dart';
import 'package:app/views/map/pickup_map_screen.dart';
import 'package:app/views/mypage/mypage_screen.dart';
import 'package:app/views/sell/sell_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  // 앱 첫 화면은 로그인이므로, 아래 탭 화면을 직접 띄워 확인한다.
  Future<void> openApp(WidgetTester tester, {AuthProvider? auth}) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => auth ?? AuthProvider(),
        child: MaterialApp(theme: AppTheme.light, home: const MainTabScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder tab(String label) => find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(label),
  );

  testWidgets('아래 탭 5개가 순서대로 보인다', (tester) async {
    await openApp(tester);

    final labels = tester
        .widgetList<NavigationDestination>(find.byType(NavigationDestination))
        .map((d) => d.label)
        .toList();
    expect(labels, ['홈', '지도', '등록', '에코봇', '마이페이지']);
  });

  testWidgets('처음에는 홈 탭의 앱 홈 화면이 보인다', (tester) async {
    await openApp(tester);

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('준비 중'), findsNothing);
  });

  testWidgets('에코봇 탭을 누르면 준비 중 화면이 보인다', (tester) async {
    await openApp(tester);

    await tester.tap(tab('에코봇'));
    await tester.pumpAndSettle();
    expect(find.text('에코봇 화면을 만들고 있어요.'), findsOneWidget);
    expect(find.text('준비 중'), findsOneWidget);
  });

  testWidgets('지도 탭을 누르면 수거 지도 화면이 보이고, 누를 때마다 새로 만든다', (tester) async {
    await openApp(tester);

    Key? mapKey() => tester
        .widget<PickupMapScreen>(
          find.byType(PickupMapScreen, skipOffstage: false),
        )
        .key;

    await tester.tap(tab('지도'));
    await tester.pumpAndSettle();
    expect(find.byType(PickupMapScreen), findsOneWidget);
    expect(find.text('준비 중'), findsNothing);
    final first = mapKey();

    // 홈에 갔다가 지도를 다시 누르면 키가 바뀌어 새로 불러온다
    await tester.tap(tab('홈'));
    await tester.pumpAndSettle();
    await tester.tap(tab('지도'));
    await tester.pumpAndSettle();
    expect(mapKey(), isNot(first));
  });

  testWidgets('마이페이지 탭을 누르면 마이페이지 화면이 보인다', (tester) async {
    await openApp(tester);

    await tester.tap(tab('마이페이지'));
    await tester.pumpAndSettle();
    expect(find.byType(MypageScreen), findsOneWidget);
    expect(find.text('준비 중'), findsNothing);
  });

  testWidgets('마이페이지 탭을 다시 누르면 그사이 결제한 주문이 보인다', (tester) async {
    DummyMaterialStore.reset();
    DummyOrderStore.reset();
    addTearDown(() {
      DummyMaterialStore.reset();
      DummyOrderStore.reset();
    });
    const buyer = DummyOrderStore.sampleBuyer;
    final auth = AuthProvider()
      ..setMember(memberType: buyer.type, memberId: buyer.id, name: buyer.name);
    await openApp(tester, auth: auth);

    final before = DummyOrderStore.mine(buyer).length;
    await tester.tap(tab('마이페이지'));
    await tester.pumpAndSettle();
    expect(find.text(MypageTexts.orderCount(before)), findsOneWidget);

    // 홈으로 갔다가 주문 하나를 결제한 뒤 마이페이지로 돌아온다
    await tester.tap(tab('홈'));
    await tester.pumpAndSettle();
    DummyOrderStore.create(
      const OrderRequest(
        materialId: 1,
        pickupId: 2,
        quantity: 1,
        paymentMethod: PaymentMethod.card,
      ),
      buyer,
    );
    await tester.tap(tab('마이페이지'));
    await tester.pumpAndSettle();
    expect(find.text(MypageTexts.orderCount(before + 1)), findsOneWidget);
  });

  group('등록 탭', () {
    testWidgets('로그인 정보가 없으면 안내만 보이고 화면이 열리지 않는다', (tester) async {
      await openApp(tester);

      await tester.tap(tab('등록'));
      await tester.pump();

      expect(find.text(MainTabScreen.companyOnlyMessage), findsOneWidget);
      expect(find.text('판매 등록 화면을 만들고 있어요.'), findsNothing);
      // 탭 선택은 그대로 홈
      final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(bar.selectedIndex, 0);
    });

    testWidgets('개인 회원이면 안내만 보인다', (tester) async {
      final auth = AuthProvider()
        ..setMember(memberType: MemberType.individual, name: '개인');
      await openApp(tester, auth: auth);

      await tester.tap(tab('등록'));
      await tester.pump();

      expect(find.text(MainTabScreen.companyOnlyMessage), findsOneWidget);
      expect(find.text('판매 등록 화면을 만들고 있어요.'), findsNothing);
    });

    testWidgets('기업 회원이면 판매 등록 화면이 위로 열리고 뒤로 가면 돌아온다', (tester) async {
      final auth = AuthProvider()
        ..setMember(memberType: MemberType.company, name: '기업');
      await openApp(tester, auth: auth);

      await tester.tap(tab('등록'));
      await tester.pumpAndSettle();

      expect(find.text(MainTabScreen.companyOnlyMessage), findsNothing);
      expect(find.byType(SellScreen), findsOneWidget);

      await tester.tap(find.byKey(const Key('sell_back'))); // 왼쪽 위 화살표
      await tester.pumpAndSettle();
      expect(find.byType(SellScreen), findsNothing);

      // 폰의 뒤로 가기도 돌아온다
      await tester.tap(tab('등록'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(SellScreen), findsNothing);
      expect(find.byType(HomeScreen).hitTestable(), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets('등록을 마치고 돌아오면 홈 탭이 보인다', (tester) async {
      final auth = AuthProvider()
        ..setMember(memberType: MemberType.company, name: '기업');
      await openApp(tester, auth: auth);
      await tester.tap(tab('지도'));
      await tester.pumpAndSettle();

      await tester.tap(tab('등록'));
      await tester.pumpAndSettle();
      // 등록 성공(4단계)과 같이 판매 등록 화면이 true를 돌려주고 닫힌다
      final before = tester
          .widget(find.byType(HomeScreen, skipOffstage: false))
          .key;
      tester.state<NavigatorState>(find.byType(Navigator)).pop(true);
      await tester.pumpAndSettle();

      expect(
        find.byType(HomeScreen).hitTestable(),
        findsOneWidget,
        reason: '홈 탭이 보인다',
      );
      // 홈 화면을 새로 만들어 목록을 다시 불러온다 (앱 홈 PRD 3-f)
      expect(
        tester.widget(find.byType(HomeScreen, skipOffstage: false)).key,
        isNot(before),
      );
    });
  });
}
