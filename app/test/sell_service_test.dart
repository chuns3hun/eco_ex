import 'dart:convert';

import 'package:app/core/api_client.dart';
import 'package:app/features/sell/dummy_material_store.dart';
import 'package:app/features/sell/sell_service.dart';
import 'package:app/models/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final fixedRequest = MaterialRequest.fixed(
  name: '알루미늄 트러스',
  category: '금속',
  quantity: 12,
  weightKg: 120.5,
  originPrice: 800000,
  price: 726000,
  pickupLocation: 'KINTEX 4홀',
  photoPath: 'pubspec.yaml', // 서버 모드 테스트에서 실제로 읽는 파일 (새로 만들지 않음)
);

final timesaleRequest = MaterialRequest.timesale(
  name: '라운지 체어',
  category: '가구',
  quantity: 4,
  weightKg: 48,
  originPrice: 300000,
  timesale: TimesaleTerms(
    startPrice: 160000,
    minPrice: 100000,
    dropPerHour: 10000,
    startAt: DateTime(2026, 9, 28, 10),
    deadline: DateTime(2026, 9, 30, 18),
  ),
  pickupLocation: 'KINTEX 4홀',
  photoPath: '/photos/chair.jpg',
);

http.Response jsonResponse(Object? body, int status) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

void main() {
  setUp(DummyMaterialStore.reset);

  group('더미 모드', () {
    SellService dummy() => SellService(
      useDummy: true,
      dummyDelay: Duration.zero,
      dummySeller: (id: 3, name: '(주)그린전시'),
      client: ApiClient(
        readToken: () async => null,
        client: MockClient((_) async => fail('더미 모드는 서버에 요청하지 않는다')),
      ),
    );

    test('정가 자재: v1 모양으로 돌려주고, 판매자는 로그인한 기업 회원', () async {
      final item = await dummy().registerMaterial(fixedRequest);

      expect(item.materialId, 7); // 예시 자재 6개 다음
      expect(item.saleType, SaleType.fixed);
      expect(item.conditionGrade, isNull); // 등급 분석 전
      expect(item.price, 726000);
      expect(item.weightKg, 120.5);
      expect(item.timesale, isNull);
      expect(item.sellerId, 3);
      expect(item.sellerName, '(주)그린전시');
      expect(DummyMaterialStore.materials.last['weight_kg'], '120.50');
    });

    test('타임세일 자재: price는 비고 타임세일 조건이 들어간다', () async {
      final service = dummy();
      await service.registerMaterial(fixedRequest);
      final item = await service.registerMaterial(timesaleRequest);

      expect(item.materialId, 8); // 차례로
      expect(item.price, isNull);
      expect(item.currentPrice, 160000);
      expect(item.timesale!.minPrice, 100000);
      expect(item.timesale!.deadline, DateTime(2026, 9, 30, 18));
      expect(item.photoUrl, '/photos/chair.jpg');
    });

    test('수거 슬롯: 번호를 붙여 시간순으로 돌려준다', () async {
      final service = dummy();
      final item = await service.registerMaterial(timesaleRequest);

      final slots = await service.registerSlots(
        PickupSlotRequest(
          materialId: item.materialId,
          pickupTimes: [DateTime(2026, 9, 30, 15), DateTime(2026, 9, 30, 14)],
        ),
      );

      expect(slots.map((s) => s.pickupTime.hour), [14, 15]);
      // 예시 슬롯 12개(자재 1~4번 × 3개) 다음 번호부터
      expect(slots.map((s) => s.pickupId).toSet(), {13, 14});
      expect(DummyMaterialStore.slotsOf(item.materialId), hasLength(2));
    });

    test('없는 자재의 수거 슬롯은 404', () async {
      await expectLater(
        dummy().registerSlots(
          PickupSlotRequest(materialId: 99, pickupTimes: [DateTime(2026)]),
        ),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'code', 404)),
      );
    });
  });

  group('예시 자재의 수거 장소·슬롯', () {
    test('장소는 KINTEX·COEX·SETEC으로 나뉜다 (지도 핀 여러 개)', () {
      final locations = {
        for (final m in DummyMaterialStore.materials) m['pickup_location'],
      };
      expect(locations, {'KINTEX 제1전시장 4홀', 'COEX A홀', 'SETEC 제2전시장'});
    });

    test('자재 1~4번에 슬롯 3개, 14시는 예약됨. 날짜는 앱을 켠 날 기준', () {
      final now = DateTime.now();
      final yesterday = DateTime(now.year, now.month, now.day - 1);
      final tomorrow = DateTime(now.year, now.month, now.day + 1);
      for (var id = 1; id <= 4; id++) {
        final slots = DummyMaterialStore.slotsOf(id);
        final times = [
          for (final s in slots) DateTime.parse(s['pickup_time'] as String),
        ];
        expect(times.map((t) => t.hour), [14, 15, 16], reason: '자재 $id');
        expect(slots.map((s) => s['is_reserved']), [true, false, false]);
        // 대기·수거 중(1·2번)은 내일, 수거 완료(3·4번)는 어제 14시
        final reservedDay = id <= 2 ? tomorrow : yesterday;
        expect(times.first.day, reservedDay.day, reason: '자재 $id');
        expect(times[1].day, tomorrow.day);
      }
      expect(DummyMaterialStore.slotsOf(5), isEmpty); // 팔린 자재
    });

    test('reserve: 슬롯은 예약됨, 자재 수량은 줄어든다', () {
      DummyMaterialStore.reserve(pickupId: 2, quantity: 3); // 자재 1번 15시

      expect(DummyMaterialStore.findSlot(2)!['is_reserved'], isTrue);
      expect(DummyMaterialStore.findMaterial(1)!['quantity'], 21); // 24 − 3
      expect(DummyMaterialStore.findMaterial(99), isNull);
    });
  });

  group('서버 모드', () {
    test(
      '자재는 multipart로 /materials/, 슬롯은 JSON으로 /materials/{id}/pickup-slots/',
      () async {
        final seen = <String, http.Request>{};
        final service = SellService(
          useDummy: false,
          client: ApiClient(
            readToken: () async => 'token',
            client: MockClient((request) async {
              seen[request.url.path] = request;
              if (request.url.path.endsWith('/pickup-slots/')) {
                return jsonResponse([
                  {
                    'pickup_id': 1,
                    'pickup_time': '2026-09-30T14:00:00+09:00',
                    'is_reserved': false,
                  },
                ], 201);
              }
              return jsonResponse({
                'material_id': 7,
                'name': '알루미늄 트러스',
                'category': '금속',
                'condition_grade': null,
                'sale_type': 'FIXED',
                'quantity': 12,
                'weight_kg': '120.50',
                'origin_price': 800000,
                'price': 726000,
                'current_price': 726000,
                'photo_url': 'http://x/media/a.jpg',
                'pickup_location': 'KINTEX 4홀',
                'seller': {'company_id': 1, 'company_name': '(주)그린전시'},
                'timesale': null,
              }, 201);
            }),
          ),
        );

        final item = await service.registerMaterial(fixedRequest);
        await service.registerSlots(
          PickupSlotRequest(
            materialId: item.materialId,
            pickupTimes: [DateTime.utc(2026, 9, 30, 5)],
          ),
        );

        final material = seen['/api/v1/materials/']!;
        expect(
          material.headers['Content-Type'],
          startsWith('multipart/form-data'),
        );
        final body = utf8.decode(material.bodyBytes, allowMalformed: true);
        expect(body, contains('name="sale_type"\r\n\r\nFIXED'));
        expect(body, contains('name="price"\r\n\r\n726000'));
        expect(body, isNot(contains('name="start_price"')));
        expect(body, contains('name="photo"'));

        final slots = seen['/api/v1/materials/7/pickup-slots/']!;
        expect(jsonDecode(slots.body), {
          'pickup_times': ['2026-09-30T05:00:00.000Z'],
        });
      },
    );

    test('응답 모양이 다르면 "서버 응답을 읽을 수 없습니다."', () async {
      final service = SellService(
        useDummy: false,
        client: ApiClient(
          readToken: () async => null,
          client: MockClient((_) async => jsonResponse({'ok': true}, 201)),
        ),
      );

      await expectLater(
        service.registerSlots(
          PickupSlotRequest(materialId: 1, pickupTimes: [DateTime(2026)]),
        ),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            ApiClient.formatError,
          ),
        ),
      );
    });
  });
}
