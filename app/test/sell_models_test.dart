import 'package:app/core/app_format.dart';
import 'package:app/features/sell/sell_provider.dart';
import 'package:app/models/material.dart';
import 'package:app/models/sell_texts.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// 판매 등록 3단계: 글자·선택 목록, 판매 방식, 요청·응답 변환, 표시 모양
void main() {
  group('SellTexts', () {
    test('카테고리는 회원가입과 같은 5개 (v1 material.category)', () {
      expect(SellTexts.categories, ['목재', '금속', '가전', '가구', '물류']);
      expect(SellTexts.categoryChipLabel('가구'), '#가구');
    });

    test('수거 시간 칩: 09~18시, 1시간씩 9개', () {
      expect(SellTexts.slotHours.first, 9);
      expect(SellTexts.slotHours.last, 17);
      expect(SellTexts.slotHours.length, 9);
    });

    test('탭 이름과 순서: 전시 소품(타임세일) → 전시 자재(정가)', () {
      expect(SaleType.values.map(SellTexts.tabLabel), ['전시 소품', '전시 자재']);
    });

    test('등급 배지: 판정 전에는 "등급 분석 전"', () {
      expect(SellTexts.gradeBadge(null), '등급 분석 전');
      expect(SellTexts.gradeBadge('A'), 'A급');
    });

    test('완료 화면 줄 글자', () {
      expect(SellTexts.categoryPath('가구', '체어'), '가구 > 체어');
      expect(SellTexts.amountLine(4, '12.5'), '수량 4개 · 중량 12.5kg');
    });
  });

  group('SaleType', () {
    test('서버 값', () {
      expect(SaleType.timesale.serverValue, 'TIMESALE');
      expect(SaleType.fixed.serverValue, 'FIXED');
      expect(SaleType.fromServer('FIXED'), SaleType.fixed);
      expect(() => SaleType.fromServer('AUCTION'), throwsFormatException);
    });
  });

  group('MaterialRequest (multipart 칸)', () {
    test('정가: price를 보내고 타임세일 칸은 보내지 않는다', () {
      const request = MaterialRequest.fixed(
        name: '알루미늄 트러스',
        category: '금속',
        quantity: 12,
        weightKg: 120.5,
        originPrice: 800000,
        price: 726000,
        pickupLocation: 'KINTEX 4홀',
        photoPath: '/tmp/a.jpg',
      );

      expect(request.saleType, SaleType.fixed);
      expect(request.toFields(), {
        'name': '알루미늄 트러스',
        'category': '금속',
        'sale_type': 'FIXED',
        'quantity': '12',
        'weight_kg': '120.5',
        'origin_price': '800000',
        'pickup_location': 'KINTEX 4홀',
        'price': '726000',
      });
      expect(MaterialRequest.path, '/materials/');
      expect(MaterialRequest.photoField, 'photo');
    });

    test('타임세일: 타임세일 칸을 UTC로 보내고 price는 보내지 않는다', () {
      final startAt = DateTime.utc(2026, 9, 28, 1); // 한국 10:00
      final deadline = DateTime.utc(2026, 9, 30, 9); // 한국 18:00
      final request = MaterialRequest.timesale(
        name: '라운지 체어',
        category: '가구',
        quantity: 4,
        weightKg: 48,
        originPrice: 300000,
        timesale: TimesaleTerms(
          startPrice: 160000,
          minPrice: 100000,
          dropPerHour: 10000,
          startAt: startAt.toLocal(),
          deadline: deadline.toLocal(),
        ),
        pickupLocation: 'KINTEX 4홀',
        photoPath: '/tmp/b.jpg',
      );

      final fields = request.toFields();
      expect(request.saleType, SaleType.timesale);
      expect(fields['sale_type'], 'TIMESALE');
      expect(fields.containsKey('price'), isFalse);
      expect(fields['start_price'], '160000');
      expect(fields['min_price'], '100000');
      expect(fields['drop_per_hour'], '10000');
      expect(fields['start_at'], '2026-09-28T01:00:00.000Z');
      expect(fields['deadline'], '2026-09-30T09:00:00.000Z');
    });
  });

  test('PickupSlotRequest: 자재 번호가 들어간 주소, 시작 시각을 UTC로', () {
    final request = PickupSlotRequest(
      materialId: 12,
      pickupTimes: [
        DateTime.utc(2026, 9, 30, 5).toLocal(),
        DateTime.utc(2026, 9, 30, 6).toLocal(),
      ],
    );

    expect(request.path, '/materials/12/pickup-slots/');
    expect(request.toJson(), {
      'pickup_times': ['2026-09-30T05:00:00.000Z', '2026-09-30T06:00:00.000Z'],
    });
  });

  group('MaterialItem.fromJson (v1 응답)', () {
    Map<String, dynamic> json() => {
      'material_id': 12,
      'name': '화이트 라운지 체어',
      'category': '가구',
      'condition_grade': null,
      'sale_type': 'TIMESALE',
      'quantity': 4,
      'weight_kg': '48.00',
      'origin_price': 300000,
      'price': null,
      'current_price': 160000,
      'photo_url': 'http://10.0.2.2:8000/media/materials/a.jpg',
      'pickup_location': 'KINTEX 4홀',
      'seller': {'company_id': 1, 'company_name': '(주)그린전시'},
      'timesale': {
        'start_price': 160000,
        'min_price': 100000,
        'drop_per_hour': 10000,
        'start_at': '2026-09-28T10:00:00+09:00',
        'deadline': '2026-09-30T18:00:00+09:00',
        'is_ended': false,
      },
    };

    test('타임세일 자재: 중량 글자는 숫자로, 시각은 폰 시각으로', () {
      final item = MaterialItem.fromJson(json());

      expect(item.materialId, 12);
      expect(item.saleType, SaleType.timesale);
      expect(item.conditionGrade, isNull);
      expect(item.weightKg, 48.0);
      expect(item.price, isNull);
      expect(item.sellerId, 1);
      expect(item.sellerName, '(주)그린전시');
      expect(item.timesale!.startPrice, 160000);
      expect(item.timesale!.deadline, DateTime.utc(2026, 9, 30, 9).toLocal());
      expect(item.timesale!.deadline.isUtc, isFalse);
    });

    test('정가 자재: timesale은 null', () {
      final item = MaterialItem.fromJson({
        ...json(),
        'sale_type': 'FIXED',
        'price': 726000,
        'timesale': null,
      });
      expect(item.price, 726000);
      expect(item.timesale, isNull);
    });

    test('모양이 다르면 FormatException', () {
      expect(() => MaterialItem.fromJson(null), throwsFormatException);
      expect(
        () => MaterialItem.fromJson({...json()}..remove('material_id')),
        throwsFormatException,
      );
      expect(
        () => MaterialItem.fromJson({...json(), 'weight_kg': 'abc'}),
        throwsFormatException,
      );
    });
  });

  test('PickupSlot.listFromJson: 시간순으로 정리', () {
    final slots = PickupSlot.listFromJson([
      {
        'pickup_id': 32,
        'pickup_time': '2026-09-30T15:00:00+09:00',
        'is_reserved': false,
      },
      {
        'pickup_id': 31,
        'pickup_time': '2026-09-30T14:00:00+09:00',
        'is_reserved': true,
      },
    ]);

    expect(slots.map((s) => s.pickupId), [31, 32]);
    expect(slots.first.isReserved, isTrue);
    expect(() => PickupSlot.listFromJson({}), throwsFormatException);
  });

  group('AppFormat', () {
    test('쉼표와 원', () {
      expect(AppFormat.comma(0), '0');
      expect(AppFormat.comma(999), '999');
      expect(AppFormat.comma(160000), '160,000');
      expect(AppFormat.comma(999999999), '999,999,999');
      expect(AppFormat.won(726000), '726,000원');
      expect(AppFormat.won(null), '—');
      expect(AppFormat.parseInt('160,000'), 160000);
      expect(AppFormat.parseInt(''), isNull);
    });

    test('중량: 필요 없는 0은 뺀다', () {
      expect(AppFormat.weight(48), '48');
      expect(AppFormat.weight(100), '100');
      expect(AppFormat.weight(12.5), '12.5');
      expect(AppFormat.weight(12.25), '12.25');
    });

    test('날짜 모양', () {
      final d = DateTime(2026, 9, 30, 18, 5); // 수요일
      expect(AppFormat.date(d), '9월 30일 (수)');
      expect(AppFormat.fullDate(d), '2026년 9월 30일 (수)');
      expect(AppFormat.dateTime(d), '2026.09.30 (수) · 18:05');
      expect(AppFormat.slot(9), '09:00~10:00');
      expect(AppFormat.slot(17), '17:00~18:00');
    });
  });

  group('입력 규칙', () {
    TextEditingValue type(TextInputFormatter f, String old, String text) =>
        f.formatEditUpdate(
          TextEditingValue(text: old),
          TextEditingValue(text: text),
        );

    test('가격 칸: 숫자만, 쉼표, 9자리까지', () {
      const f = CommaInputFormatter();
      expect(type(f, '', '1600000').text, '1,600,000');
      expect(type(f, '', '12a3').text, '123');
      expect(type(f, '', '007').text, '7');
      expect(type(f, '999,999,999', '9999999999').text, '999,999,999');
      expect(type(f, '1', '').text, '');
    });

    test('중량 칸: 소수 둘째 자리까지', () {
      expect(type(weightInputFormatter, '', '12.345').text, '12.34');
      expect(type(weightInputFormatter, '', '12.5.1').text, '12.5');
    });
  });
}
