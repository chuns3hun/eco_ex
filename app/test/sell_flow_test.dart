import 'package:app/core/app_theme.dart';
import 'package:app/features/sell/dummy_material_store.dart';
import 'package:app/features/sell/photo_picker.dart';
import 'package:app/features/sell/sell_service.dart';
import 'package:app/models/sell_texts.dart';
import 'package:app/views/sell/sell_complete_screen.dart';
import 'package:app/views/sell/sell_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 지금 시각: 2026-09-28 (월) 10:30
final now = DateTime(2026, 9, 28, 10, 30);

/// 정해 둔 사진 경로를 돌려주는 가짜 사진 고르기
class FakePhotoPicker extends PhotoPicker {
  const FakePhotoPicker({this.path = '/photos/chair.jpg', this.fails = false});

  final String? path;
  final bool fails;

  @override
  Future<String?> pick(PhotoSource source) async {
    if (fails) throw const PhotoPickException();
    return path;
  }
}

/// 판매 등록 화면에서 칸 입력 → 등록 → 완료 화면까지 (판매 등록 PRD 9장)
void main() {
  setUp(DummyMaterialStore.reset);

  Finder key(String k) => find.byKey(Key(k));

  /// 판매 등록 화면을 위로 연다. 닫힐 때 돌려준 값을 [results]에 모은다.
  Future<List<Object?>> openSell(
    WidgetTester tester, {
    PhotoPicker picker = const FakePhotoPicker(),
    Duration delay = Duration.zero,
  }) async {
    tester.view.physicalSize = const Size(400, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final results = <Object?>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => results.add(
                await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => SellScreen(
                      sellService: SellService(
                        useDummy: true,
                        dummyDelay: delay,
                        dummySeller: (id: 1, name: '(주)그린전시'),
                      ),
                      photoPicker: picker,
                      now: () => now,
                    ),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return results;
  }

  String? errorOf(WidgetTester tester, String k) =>
      tester.widget<TextField>(key(k)).decoration?.errorText;

  Future<void> pickPhoto(WidgetTester tester) async {
    await tester.tap(key('sell_photo'));
    await tester.pumpAndSettle();
    await tester.tap(key('sell_photo_gallery'));
    await tester.pumpAndSettle();
  }

  /// 날짜 고르기 창: 처음 골라진 날짜(오늘) 그대로 확인
  Future<void> confirmDialog(WidgetTester tester) async {
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }

  /// 전시 소품: 모든 칸을 바르게 채운다 (마감·수거는 오늘, 수거 14~16시)
  Future<void> fillTimesale(WidgetTester tester) async {
    await pickPhoto(tester);
    await tester.enterText(key('sell_name'), '화이트 라운지 체어');
    await tester.tap(key('sell_category_가구'));
    await tester.enterText(key('sell_quantity'), '4');
    await tester.enterText(key('sell_weight'), '48.5');
    await tester.enterText(key('sell_originPrice'), '300000');
    await tester.tap(key('sell_deadline'));
    await tester.pumpAndSettle();
    await confirmDialog(tester); // 날짜: 오늘
    await confirmDialog(tester); // 시각: 18:00
    await tester.enterText(key('sell_startPrice'), '160000');
    await tester.enterText(key('sell_minPrice'), '100000');
    await tester.enterText(key('sell_drop'), '10000');
    await tester.enterText(key('sell_location'), 'KINTEX 4홀');
    await tester.tap(key('sell_pickup_date'));
    await tester.pumpAndSettle();
    await confirmDialog(tester);
    await tester.tap(key('sell_slot_15'));
    await tester.tap(key('sell_slot_14'));
    await tester.pump();
  }

  testWidgets('빈 칸으로 누르면 칸마다 안내, 완료 화면으로 가지 않는다', (tester) async {
    await openSell(tester);

    await tester.tap(key('sell_submit'));
    await tester.pumpAndSettle();

    expect(find.text(SellTexts.photoRequired), findsOneWidget);
    expect(errorOf(tester, 'sell_name'), SellTexts.nameRequired);
    expect(find.text(SellTexts.categoryRequired), findsOneWidget);
    expect(errorOf(tester, 'sell_startPrice'), SellTexts.startPriceRequired);
    expect(find.text(SellTexts.slotRequired), findsOneWidget);
    expect(find.byType(SellCompleteScreen), findsNothing);

    // 칸을 고치면 그 칸 안내만 사라진다
    await tester.enterText(key('sell_name'), '체어');
    await pickPhoto(tester);
    expect(errorOf(tester, 'sell_name'), isNull);
    expect(find.text(SellTexts.photoRequired), findsNothing);
    expect(find.byKey(const Key('sell_photo_preview')), findsOneWidget);
    expect(find.text(SellTexts.categoryRequired), findsOneWidget);
  });

  testWidgets('가격 관계가 틀리면 그 칸 아래 안내', (tester) async {
    await openSell(tester);
    await fillTimesale(tester);
    await tester.enterText(key('sell_minPrice'), '200000');

    await tester.tap(key('sell_submit'));
    await tester.pumpAndSettle();

    expect(errorOf(tester, 'sell_minPrice'), SellTexts.minPriceTooHigh);
    expect(find.byType(SellCompleteScreen), findsNothing);
  });

  testWidgets('전시 소품 등록: 로딩 → 완료 화면(등급 분석 전, 수거 일정) → 홈으로', (tester) async {
    final results = await openSell(
      tester,
      delay: const Duration(milliseconds: 500),
    );
    await fillTimesale(tester);

    await tester.tap(key('sell_submit'));
    await tester.pump();
    expect(
      find.descendant(
        of: key('sell_submit'),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.byType(SellCompleteScreen), findsOneWidget);
    expect(find.text('가구 > 화이트 라운지 체어'), findsOneWidget);
    expect(find.text('등급 분석 전'), findsOneWidget);
    expect(find.text('수량 4개 · 중량 48.5kg'), findsOneWidget);
    expect(find.text('160,000원'), findsOneWidget);
    expect(find.text('100,000원'), findsOneWidget);
    expect(find.text('마감 2026.09.28 (월) · 18:00'), findsOneWidget);
    expect(find.text('2026년 9월 28일 (월)'), findsOneWidget);
    expect(find.text('14:00~15:00'), findsOneWidget);
    expect(find.text('15:00~16:00'), findsOneWidget);
    // 판매 등록 화면은 true를 돌려주고 바뀌었다 (메인 탭은 홈 탭으로)
    expect(results, [true]);
    expect(find.byType(SellScreen), findsNothing);

    // 더미 자재 목록에 남는다
    final added = DummyMaterialStore.materials.last;
    expect(added['sale_type'], 'TIMESALE');
    expect(
      DummyMaterialStore.slotsOf(added['material_id'] as int),
      hasLength(2),
    );

    await tester.tap(key('sell_complete_home'));
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('작성 중 나가기: 확인 창, 계속 작성 / 나가기', (tester) async {
    await openSell(tester);
    await tester.enterText(key('sell_name'), '체어');

    await tester.tap(key('sell_back'));
    await tester.pumpAndSettle();
    expect(find.text(SellTexts.leaveTitle), findsOneWidget);

    await tester.tap(key('sell_leave_stay'));
    await tester.pumpAndSettle();
    expect(find.byType(SellScreen), findsOneWidget);

    await tester.binding.handlePopRoute(); // 폰의 뒤로 가기
    await tester.pumpAndSettle();
    await tester.tap(key('sell_leave_confirm'));
    await tester.pumpAndSettle();
    expect(find.byType(SellScreen), findsNothing);
  });

  testWidgets('사진을 불러오지 못하면 안내', (tester) async {
    await openSell(tester, picker: const FakePhotoPicker(fails: true));

    await pickPhoto(tester);

    expect(find.text(SellTexts.photoFailed), findsOneWidget);
    expect(find.byKey(const Key('sell_photo_preview')), findsNothing);
  });
}
