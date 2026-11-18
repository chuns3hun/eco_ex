import 'package:flutter_test/flutter_test.dart';

import 'package:app/features/mypage/mypage_service.dart';
import 'package:app/models/member_type.dart';
import 'package:app/models/order_item.dart';

void main() {
  late MypageService svc;

  setUp(() {
    // 더미 모드 + 지연 없음
    svc = MypageService(useDummy: true, dummyDelay: Duration.zero);
  });

  group('MypageService 더미 모드', () {
    test('fetchProfile(isCompany: false) 는 개인 회원 UserInfo 를 반환한다', () async {
      final profile = await svc.fetchProfile(isCompany: false);

      expect(profile.memberType, MemberType.individual);
      expect(profile.isCompany, isFalse);
      expect(profile.email, 'personal@ecoex.com');
      expect(profile.interestRegion, isNotNull);
    });

    test('fetchProfile(isCompany: true) 는 기업 회원 UserInfo 를 반환한다', () async {
      final profile = await svc.fetchProfile(isCompany: true);

      expect(profile.memberType, MemberType.company);
      expect(profile.isCompany, isTrue);
      expect(profile.companyName, '(주)그린전시');
      expect(profile.businessNumber, isNotNull);
    });

    test('fetchOrders 는 DummyOrderStore 의 더미 주문 목록을 반환한다', () async {
      const buyer = (
        type: MemberType.individual,
        id: 1,
        name: '김에코',
      );
      final orders = await svc.fetchOrders(buyer: buyer);

      // DummyOrderStore 에는 초기 주문 4개가 있다 (seed)
      expect(orders, isNotEmpty);
      for (final o in orders) {
        expect(o, isA<OrderItem>());
        expect(o.orderId, greaterThan(0));
        expect(o.materialName, isNotEmpty);
      }
    });
  });
}
