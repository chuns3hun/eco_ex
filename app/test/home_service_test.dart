import 'dart:convert';

import 'package:app/core/api_client.dart';
import 'package:app/features/home/home_provider.dart';
import 'package:app/features/home/home_service.dart';
import 'package:app/features/sell/dummy_material_store.dart';
import 'package:app/models/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response jsonResponse(Object? body, int status) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

/// 앱 홈 서비스·Provider (앱 홈 PRD 3-h, 3-j, 5장)
void main() {
  setUp(DummyMaterialStore.reset);

  group('지금 가격 (v1 pricing.py와 같은 식)', () {
    final timesale = MaterialTimesale(
      startPrice: 250000,
      minPrice: 100000,
      dropPerHour: 10000,
      startAt: DateTime(2026, 9, 28, 10),
      deadline: DateTime(2026, 9, 30, 18),
      isEnded: false,
    );
    int priceAt(DateTime now) => HomeService.currentPrice(timesale, now);

    test('시작 전·시작 순간은 시작가', () {
      expect(priceAt(DateTime(2026, 9, 28, 9)), 250000);
      expect(priceAt(DateTime(2026, 9, 28, 10)), 250000);
    });

    test('지난 시간은 시간 단위로 내림', () {
      expect(priceAt(DateTime(2026, 9, 28, 10, 59)), 250000);
      expect(priceAt(DateTime(2026, 9, 28, 23)), 120000); // 13시간
    });

    test('최저가 아래로는 내려가지 않는다', () {
      expect(priceAt(DateTime(2026, 9, 29, 12)), 100000); // 26시간 → 최저가
    });
  });

  group('더미 모드', () {
    HomeService dummy() => HomeService(
      useDummy: true,
      dummyDelay: Duration.zero,
      client: ApiClient(
        readToken: () async => null,
        client: MockClient((_) async => fail('더미 모드는 서버에 요청하지 않는다')),
      ),
    );

    test('예시 6개 중 팔린 것·마감된 것을 빼고 최근 등록 순 4개', () async {
      final items = await dummy().fetchMaterials();

      expect(items.map((m) => m.materialId), [4, 3, 2, 1]);
      expect(items.map((m) => m.name), isNot(contains('물류 팔레트')));
      expect(items.map((m) => m.name), isNot(contains('전시 부스 의자')));
    });

    test('타임세일 지금 가격은 불러올 때 계산한다', () async {
      final items = await dummy().fetchMaterials();
      final fridge = items.firstWhere((m) => m.name == '전시용 냉장고');
      final led = items.firstWhere((m) => m.name == 'LED 스포트라이트');

      expect(fridge.currentPrice, 120000); // 250,000 − 10,000 × 13
      expect(led.currentPrice, 85000); // 180,000 − 5,000 × 19
    });

    test('판매 등록한 자재가 맨 앞', () async {
      DummyMaterialStore.addMaterial(
        const MaterialRequest.fixed(
          name: '새 선반',
          category: '금속',
          quantity: 3,
          weightKg: 30,
          originPrice: 90000,
          price: 50000,
          pickupLocation: 'KINTEX',
          photoPath: '/photos/new.jpg',
        ),
        (id: 1, name: '(주)그린전시'),
      );

      final items = await dummy().fetchMaterials();
      expect(items.first.name, '새 선반');
      expect(items.first.materialId, 7);
    });
  });

  group('서버 모드', () {
    test('GET /materials/ 로 받은 목록을 그대로 읽는다', () async {
      String? path;
      final service = HomeService(
        useDummy: false,
        client: ApiClient(
          readToken: () async => null,
          client: MockClient((request) async {
            if (request.method != 'GET') return http.Response('', 405);
            path = request.url.path;
            return jsonResponse([DummyMaterialStore.materials.first], 200);
          }),
        ),
      );

      final items = await service.fetchMaterials();
      expect(path, '/api/v1/materials/');
      expect(items.single.name, 'MDF 합판 패널');
    });

    test('목록이 아니면 "서버 응답을 읽을 수 없습니다."', () async {
      final service = HomeService(
        useDummy: false,
        client: ApiClient(
          readToken: () async => null,
          client: MockClient((_) async => jsonResponse({'ok': true}, 200)),
        ),
      );
      await expectLater(
        service.fetchMaterials(),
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

  group('HomeProvider', () {
    test('불러오면 정가 / 타임세일로 나뉜다', () async {
      final provider = HomeProvider(
        service: HomeService(useDummy: true, dummyDelay: Duration.zero),
      );
      await provider.load();

      expect(provider.hasLoaded, isTrue);
      expect(provider.fixedItems.map((m) => m.name), ['알루미늄 트러스', 'MDF 합판 패널']);
      expect(provider.timesaleItems.map((m) => m.name), [
        'LED 스포트라이트',
        '전시용 냉장고',
      ]);
      // 냉장고가 24시간 미만이라 1초마다 다시 그린다
      expect(provider.hasCountdown(DateTime.now()), isTrue);
    });

    test('처음 불러오기 실패: 오류 문구, 목록 없음', () async {
      final provider = HomeProvider(
        service: HomeService(
          useDummy: false,
          client: ApiClient(
            readToken: () async => null,
            client: MockClient((_) async => throw http.ClientException('x')),
          ),
        ),
      );
      await provider.load();

      expect(provider.hasLoaded, isFalse);
      expect(provider.error, ApiClient.connectionError);
      expect(provider.isLoading, isFalse);
    });

    test('새로고침 실패: 목록은 그대로, 문구만 돌려준다', () async {
      var fail = false;
      final provider = HomeProvider(
        service: HomeService(
          useDummy: false,
          client: ApiClient(
            readToken: () async => null,
            client: MockClient(
              (_) async => fail
                  ? http.Response('', 500)
                  : jsonResponse([DummyMaterialStore.materials.first], 200),
            ),
          ),
        ),
      );
      await provider.load();
      expect(provider.fixedItems, hasLength(1));

      fail = true;
      expect(await provider.refresh(), ApiClient.serverError);
      expect(provider.fixedItems, hasLength(1)); // 그대로
      expect(provider.error, isNull); // 처음 불러오기 오류가 아니다

      fail = false;
      expect(await provider.refresh(), isNull); // 성공하면 null
    });
  });
}
