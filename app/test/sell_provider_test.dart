import 'dart:async';

import 'package:app/core/api_client.dart';
import 'package:app/features/sell/dummy_material_store.dart';
import 'package:app/features/sell/sell_provider.dart';
import 'package:app/features/sell/sell_service.dart';
import 'package:app/models/material.dart';
import 'package:app/models/sell_texts.dart';
import 'package:flutter_test/flutter_test.dart';

/// 지금 시각: 2026-09-28 (월) 10:30
final now = DateTime(2026, 9, 28, 10, 30);

/// 결과를 직접 정하는 가짜 서비스 (기본은 더미처럼 성공)
class FakeSellService extends SellService {
  FakeSellService({this.onMaterial, this.onSlots})
    : super(
        useDummy: true,
        dummyDelay: Duration.zero,
        dummySeller: (id: 1, name: '(주)그린전시'),
      );

  final Future<MaterialItem> Function(MaterialRequest)? onMaterial;
  final Future<List<PickupSlot>> Function(PickupSlotRequest)? onSlots;
  final List<MaterialRequest> materials = [];
  final List<PickupSlotRequest> slotRequests = [];

  @override
  Future<MaterialItem> registerMaterial(MaterialRequest request) {
    materials.add(request);
    return onMaterial?.call(request) ?? super.registerMaterial(request);
  }

  @override
  Future<List<PickupSlot>> registerSlots(PickupSlotRequest request) {
    slotRequests.add(request);
    return onSlots?.call(request) ?? super.registerSlots(request);
  }
}

const okForm = SellForm(
  name: ' 라운지 체어 ',
  quantity: '4',
  weight: '48.5',
  price: '726,000',
  originPrice: '300,000',
  startPrice: '160,000',
  minPrice: '100,000',
  drop: '10,000',
  location: ' KINTEX 4홀 ',
);

void main() {
  setUp(DummyMaterialStore.reset);

  /// 고르는 값을 모두 채운 Provider (전시 소품 탭)
  SellProvider ready(SellService service, {SaleType type = SaleType.timesale}) {
    return SellProvider(service: service, now: () => now)
      ..selectSaleType(type)
      ..setPhoto('/photos/a.jpg')
      ..selectCategory('가구')
      ..setDeadline(DateTime(2026, 9, 30, 18))
      ..setPickupDate(DateTime(2026, 9, 30))
      ..toggleSlot(15)
      ..toggleSlot(14);
  }

  test('처음에는 전시 소품 탭', () {
    expect(
      SellProvider(service: FakeSellService()).saleType,
      SaleType.timesale,
    );
  });

  group('칸 검사 (PRD 3-h)', () {
    test('전시 소품: 모두 비면 칸마다 안내, 서버에 요청하지 않는다', () async {
      final service = FakeSellService();
      final provider = SellProvider(service: service, now: () => now);

      expect(await provider.submit(const SellForm()), isNull);

      expect(provider.errorOf(SellField.photo), SellTexts.photoRequired);
      expect(provider.errorOf(SellField.name), SellTexts.nameRequired);
      expect(provider.errorOf(SellField.category), SellTexts.categoryRequired);
      expect(provider.errorOf(SellField.quantity), SellTexts.quantityRequired);
      expect(provider.errorOf(SellField.weight), SellTexts.weightRequired);
      expect(
        provider.errorOf(SellField.originPrice),
        SellTexts.originPriceRequired,
      );
      expect(provider.errorOf(SellField.deadline), SellTexts.deadlineRequired);
      expect(
        provider.errorOf(SellField.startPrice),
        SellTexts.startPriceRequired,
      );
      expect(provider.errorOf(SellField.minPrice), SellTexts.minPriceRequired);
      expect(provider.errorOf(SellField.drop), SellTexts.dropRequired);
      expect(provider.errorOf(SellField.location), SellTexts.locationRequired);
      expect(
        provider.errorOf(SellField.pickupDate),
        SellTexts.pickupDateRequired,
      );
      expect(provider.errorOf(SellField.slots), SellTexts.slotRequired);
      expect(provider.errorOf(SellField.price), isNull); // 정가 칸은 안 본다
      expect(provider.firstError, SellField.photo);
      expect(service.materials, isEmpty);
    });

    test('전시 자재: 판매가를 보고, 타임세일 칸은 보지 않는다', () async {
      final provider = SellProvider(service: FakeSellService(), now: () => now)
        ..selectSaleType(SaleType.fixed);

      await provider.submit(const SellForm());

      expect(provider.errorOf(SellField.price), SellTexts.priceRequired);
      expect(provider.errorOf(SellField.deadline), isNull);
      expect(provider.errorOf(SellField.startPrice), isNull);
    });

    test('수량 1개 미만, 중량 0', () async {
      final provider = ready(FakeSellService());
      await provider.submit(
        const SellForm(
          name: 'a',
          quantity: '0',
          weight: '0',
          originPrice: '1',
          startPrice: '10',
          minPrice: '5',
          drop: '1',
          location: 'b',
        ),
      );
      expect(provider.errorOf(SellField.quantity), SellTexts.quantityTooSmall);
      expect(provider.errorOf(SellField.weight), SellTexts.weightInvalid);
    });

    test('최저가 > 시작가', () async {
      final provider = ready(FakeSellService());
      await provider.submit(
        const SellForm(
          name: 'a',
          quantity: '1',
          weight: '1',
          originPrice: '1',
          startPrice: '100,000',
          minPrice: '160,000',
          drop: '1,000',
          location: 'b',
        ),
      );
      expect(provider.errorOf(SellField.minPrice), SellTexts.minPriceTooHigh);
      expect(provider.errorOf(SellField.drop), isNull);
    });

    test('하락폭 > (시작가 − 최저가), 하락폭 0', () async {
      Future<String?> dropError(String start, String min, String drop) async {
        final provider = ready(FakeSellService());
        await provider.submit(
          SellForm(
            name: 'a',
            quantity: '1',
            weight: '1',
            originPrice: '1',
            startPrice: start,
            minPrice: min,
            drop: drop,
            location: 'b',
          ),
        );
        return provider.errorOf(SellField.drop);
      }

      expect(
        await dropError('160,000', '100,000', '60,001'),
        SellTexts.dropTooLarge,
      );
      expect(await dropError('160,000', '100,000', '60,000'), isNull);
      expect(
        await dropError('160,000', '100,000', '0'),
        SellTexts.dropTooSmall,
      );
      // 시작가 = 최저가면 하락폭은 0보다 클 수 없다 (PRD 3-h 검사 규칙)
      expect(await dropError('100', '100', '1'), SellTexts.dropTooLarge);
    });

    test('마감 일시가 지금 이전이거나 같으면 안내', () async {
      final provider = ready(FakeSellService())..setDeadline(now);
      await provider.submit(okForm);
      expect(provider.errorOf(SellField.deadline), SellTexts.deadlinePast);
    });

    test('오늘의 지난 시간 칩은 못 고르고, 날짜를 오늘로 바꾸면 풀린다', () {
      final provider = ready(FakeSellService()); // 9/30 14시, 15시

      provider.setPickupDate(DateTime(2026, 9, 28)); // 오늘 (지금 10:30)
      expect(provider.isPastSlot(10), isTrue); // 10:00 시작은 이미 지남
      expect(provider.isPastSlot(11), isFalse);
      expect(provider.slots, {14, 15}); // 오늘이어도 지나지 않은 시간은 남는다

      provider.toggleSlot(9);
      provider.setPickupDate(DateTime(2026, 9, 28));
      expect(provider.slots.contains(9), isFalse);
    });

    test('화면을 오래 켜 둬서 고른 시간이 지나면 안내', () async {
      var clock = now;
      final provider =
          SellProvider(service: FakeSellService(), now: () => clock)
            ..setPhoto('/a.jpg')
            ..selectCategory('가구')
            ..setDeadline(DateTime(2026, 9, 30, 18))
            ..setPickupDate(DateTime(2026, 9, 28))
            ..toggleSlot(11);
      clock = DateTime(2026, 9, 28, 11, 5);

      await provider.submit(okForm);
      expect(provider.errorOf(SellField.slots), SellTexts.slotPast);
    });

    test('칸을 고치면 그 칸 안내만, 탭을 바꾸면 모두 지운다', () async {
      final provider = SellProvider(service: FakeSellService(), now: () => now);
      await provider.submit(const SellForm());

      provider.clearError(SellField.name);
      provider.selectCategory('목재');
      expect(provider.errorOf(SellField.name), isNull);
      expect(provider.errorOf(SellField.category), isNull);
      expect(provider.errorOf(SellField.photo), isNotNull);

      provider.selectSaleType(SaleType.fixed);
      expect(provider.hasErrors, isFalse);
    });
  });

  group('등록', () {
    test('전시 소품: 시작 시각은 누른 순간, 쉼표·공백을 빼고 보낸다', () async {
      final service = FakeSellService();
      final provider = ready(service);

      final result = await provider.submit(okForm);

      expect(result, isNotNull);
      final sent = service.materials.single;
      expect(sent.saleType, SaleType.timesale);
      expect(sent.name, '라운지 체어');
      expect(sent.pickupLocation, 'KINTEX 4홀');
      expect(sent.weightKg, 48.5);
      expect(sent.price, isNull);
      expect(sent.timesale!.startPrice, 160000);
      expect(sent.timesale!.startAt, now);
      // 수거 시간은 고른 날짜의 시작 시각, 시간순
      expect(service.slotRequests.single.pickupTimes, [
        DateTime(2026, 9, 30, 14),
        DateTime(2026, 9, 30, 15),
      ]);
      expect(result!.material.timesale!.minPrice, 100000);
      expect(result.slots, hasLength(2));
      expect(provider.isLoading, isFalse);
    });

    test('전시 자재: 판매가를 보내고 타임세일 칸은 보내지 않는다', () async {
      final service = FakeSellService();
      final provider = ready(service, type: SaleType.fixed);

      await provider.submit(okForm);

      final sent = service.materials.single;
      expect(sent.saleType, SaleType.fixed);
      expect(sent.price, 726000);
      expect(sent.timesale, isNull);
    });

    test('수거 슬롯만 실패하면 버튼 위 안내, 다시 누르면 슬롯만 보낸다 (PRD 10-9)', () async {
      var failSlots = true;
      late FakeSellService service;
      service = FakeSellService(
        onSlots: (request) async {
          if (failSlots) throw const ApiException(ApiClient.connectionError);
          return [];
        },
      );
      final provider = ready(service);

      expect(await provider.submit(okForm), isNull);
      expect(provider.formError, ApiClient.connectionError);

      failSlots = false;
      expect(await provider.submit(okForm), isNotNull);
      expect(service.materials, hasLength(1)); // 자재는 한 번만
      expect(service.slotRequests, hasLength(2));
    });

    test('서버 칸별 오류는 그 칸 아래, 모르는 칸은 버튼 위', () async {
      final provider = ready(
        FakeSellService(
          onMaterial: (_) => throw const ApiException(
            ApiClient.badRequestError,
            statusCode: 400,
            fieldErrors: {
              'min_price': ['최저가는 시작가보다 클 수 없습니다.'],
              'start_at': ['날짜 형식이 아닙니다.'],
            },
          ),
        ),
      );

      await provider.submit(okForm);

      expect(provider.errorOf(SellField.minPrice), '최저가는 시작가보다 클 수 없습니다.');
      expect(provider.formError, '날짜 형식이 아닙니다.');
    });

    test('pickup_times 오류는 시간 칩 아래', () async {
      final provider = ready(
        FakeSellService(
          onSlots: (_) => throw const ApiException(
            ApiClient.badRequestError,
            statusCode: 400,
            fieldErrors: {
              'pickup_times': ['지난 시간은 등록할 수 없습니다: 2026-09-30 14:00'],
            },
          ),
        ),
      );

      await provider.submit(okForm);
      expect(provider.errorOf(SellField.slots), startsWith('지난 시간은'));
    });

    test('기업 회원이 아님(403): 공통 문구를 버튼 위에', () async {
      final provider = ready(
        FakeSellService(
          onMaterial: (_) => throw const ApiException(
            ApiClient.forbiddenError,
            statusCode: 403,
          ),
        ),
      );

      await provider.submit(okForm);
      expect(provider.formError, ApiClient.forbiddenError);
    });

    test('예상하지 못한 오류: 다시 시도 문구', () async {
      final provider = ready(
        FakeSellService(onMaterial: (_) => throw StateError('boom')),
      );
      await provider.submit(okForm);
      expect(provider.formError, SellTexts.unknownError);
    });

    test('로딩 중: 다시 눌러도 요청하지 않고, 고른 값도 바뀌지 않는다', () async {
      final pending = Completer<List<PickupSlot>>();
      final service = FakeSellService(onSlots: (_) => pending.future);
      final provider = ready(service);

      final first = provider.submit(okForm);
      await Future<void>.delayed(Duration.zero);
      expect(provider.isLoading, isTrue);
      expect(await provider.submit(okForm), isNull);
      provider.selectSaleType(SaleType.fixed);
      expect(provider.saleType, SaleType.timesale);

      pending.complete([]);
      expect(await first, isNotNull);
      expect(service.materials, hasLength(1));
      expect(provider.isLoading, isFalse);
    });
  });
}
