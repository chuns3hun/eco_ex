import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/app_theme.dart';
import 'package:app/features/auth/auth_provider.dart';
import 'package:app/features/mypage/mypage_provider.dart';
import 'package:app/features/mypage/mypage_service.dart';
import 'package:app/models/material.dart';
import 'package:app/models/member_type.dart';
import 'package:app/models/order_item.dart';
import 'package:app/models/user_info.dart';
import 'package:app/views/mypage/mypage_screen.dart';
import 'package:app/views/mypage/mypage_order_widgets.dart';
import 'package:app/views/mypage/mypage_widgets.dart';
import 'package:app/views/order/order_status_screen.dart';
import 'package:app/views/pickup/qr_scan_screen.dart';
import 'package:provider/provider.dart';

// ── 더미 서비스 ───────────────────────────────────────────────────────────────

/// 테스트용: MypageService를 즉시 반환하는 더미로 대체
class _FakeMypageService extends MypageService {
  _FakeMypageService({required this.profile, required this.orders})
    : super(dummyDelay: Duration.zero);

  final UserInfo profile;
  final List<OrderItem> orders;

  @override
  Future<UserInfo> fetchProfile({required bool isCompany}) async => profile;

  @override
  Future<List<OrderItem>> fetchOrders({required dynamic buyer}) async => orders;
}

// ── 더미 UserInfo ─────────────────────────────────────────────────────────────

const _individualUser = UserInfo(
  memberType: MemberType.individual,
  memberId: 3,
  name: '김문영',
  email: 'kim@example.com',
  interestRegion: '경기',
  interestCategory: '가구',
);

const _companyUser = UserInfo(
  memberType: MemberType.company,
  memberId: 1,
  name: '(주)그린전시',
  companyName: '(주)그린전시',
  email: 'company@ecoex.com',
  managerName: '박대표',
  industry: '전시 인테리어',
  businessNumber: '123-45-67890',
);

// ── 더미 OrderItem 목록 ───────────────────────────────────────────────────────

List<OrderItem> _sampleOrders() {
  final now = DateTime.now();
  OrderItem makeOrder(
    int id,
    String name,
    int qty,
    int price,
    OrderStatus status,
  ) => OrderItem(
    orderId: id,
    qrCode: 'EX-TEST-${id.toString().padLeft(4, '0')}',
    orderStatus: status,
    orderedAt: now.subtract(Duration(days: id)),
    quantity: qty,
    orderPrice: price,
    materialId: id,
    materialName: name,
    category: '기타',
    saleType: SaleType.fixed,
    photoUrl: null,
    pickupLocation: '서울',
    sellerId: 1,
    sellerName: '(주)그린전시',
    pickupId: id,
    pickupTime: now,
    paymentId: id,
    paymentAmount: price,
    paymentMethod: PaymentMethod.card,
    hasReview: false,
  );
  return [
    makeOrder(1, '알루미늄 트러스 300각', 12, 726000, OrderStatus.waiting),
    makeOrder(2, 'LED 스포트라이트', 4, 340000, OrderStatus.pickingUp),
    makeOrder(3, '화이트 라운지 체어', 2, 120000, OrderStatus.completed),
  ];
}

// ── 헬퍼 ─────────────────────────────────────────────────────────────────────

Widget _buildProviderScreen({
  required bool isCompany,
  List<OrderItem>? orders,
}) {
  final auth = AuthProvider();
  auth.setMember(
    memberType: isCompany ? MemberType.company : MemberType.individual,
    memberId: 1,
    name: isCompany ? '(주)그린전시' : '김문영',
  );
  final profile = isCompany ? _companyUser : _individualUser;
  final svc = _FakeMypageService(
    profile: profile,
    orders: orders ?? _sampleOrders(),
  );

  return MaterialApp(
    theme: AppTheme.light,
    home: MypageScreen.standalone(
      provider: MypageProvider(auth: auth, service: svc)..load(),
    ),
  );
}

Widget buildTestWidget(Widget child) =>
    MaterialApp(theme: AppTheme.light, home: child);

// ── 테스트 ────────────────────────────────────────────────────────────────────

void main() {
  group('UserProfileCard', () {
    testWidgets('개인 회원 프로필 카드 정보가 정상 렌더링된다', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          const Scaffold(body: UserProfileCard(user: _individualUser)),
        ),
      );

      expect(find.text('김문영'), findsOneWidget);
      expect(find.text('개인 회원'), findsOneWidget);
      expect(find.text('kim@example.com'), findsOneWidget);
      expect(find.text('경기'), findsOneWidget);
      expect(find.text('가구'), findsOneWidget);
      expect(find.byIcon(Icons.person), findsOneWidget);
    });

    testWidgets('기업 회원 프로필 카드 정보가 정상 렌더링된다', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          const Scaffold(body: UserProfileCard(user: _companyUser)),
        ),
      );

      expect(find.text('(주)그린전시'), findsOneWidget);
      expect(find.text('기업 회원'), findsOneWidget);
      expect(find.text('company@ecoex.com'), findsOneWidget);
      expect(find.text('박대표'), findsOneWidget);
      expect(find.text('전시 인테리어'), findsOneWidget);
      expect(find.text('123-45-67890'), findsOneWidget);
      expect(find.byIcon(Icons.business), findsOneWidget);
    });
  });

  group('OrderStatusBadge', () {
    testWidgets('주문 상태별 라벨이 올바르게 표시된다', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          const Scaffold(
            body: Column(
              children: [
                OrderStatusBadge(status: OrderStatus.waiting),
                OrderStatusBadge(status: OrderStatus.pickingUp),
                OrderStatusBadge(status: OrderStatus.completed),
              ],
            ),
          ),
        ),
      );

      expect(find.text('수거 대기'), findsOneWidget);
      expect(find.text('수거 진행 중'), findsOneWidget);
      expect(find.text('수거 완료'), findsOneWidget);
    });
  });

  group('MyOrderCard', () {
    testWidgets('주문 카드에 자재명, 수량, 가격 서식이 올바르게 표시된다', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          Scaffold(
            body: MyOrderCard(
              materialName: '알루미늄 트러스 300각',
              quantity: 12,
              orderPrice: 726000,
              orderedAt: DateTime(2026, 9, 28, 11, 20),
              status: OrderStatus.waiting,
            ),
          ),
        ),
      );

      expect(find.text('알루미늄 트러스 300각'), findsOneWidget);
      expect(find.text('수거 대기'), findsOneWidget);
      expect(find.text('12개 · 726,000원'), findsOneWidget);
    });
  });

  group('MypageScreen UI 레이아웃 통합', () {
    testWidgets('개인 회원 화면 로드 시 QR 스캔 버튼이 보이지 않고 샘플 주문 3건이 렌더링된다', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1600);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_buildProviderScreen(isCompany: false));
      await tester.pumpAndSettle();

      expect(find.text('마이페이지'), findsOneWidget);
      expect(find.byIcon(Icons.qr_code_scanner), findsNothing);
      expect(find.text('김문영'), findsOneWidget);
      expect(find.text('개인 회원'), findsOneWidget);
      expect(find.text('내 주문 내역'), findsOneWidget);
      expect(find.text('총 3건'), findsOneWidget);
      expect(find.text('알루미늄 트러스 300각'), findsOneWidget);
      expect(find.text('LED 스포트라이트'), findsOneWidget);
      expect(find.text('화이트 라운지 체어'), findsOneWidget);

      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(find.text('로그아웃'), findsOneWidget);
    });

    testWidgets('주문 카드를 누르면 그 주문의 주문 상태 화면이 열린다', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      addTearDown(tester.view.reset);

      // 주문 상태 화면은 로그인 정보(AuthProvider)를 읽는다
      final auth = AuthProvider()
        ..setMember(
          memberType: MemberType.individual,
          memberId: 1,
          name: '김에코',
        );
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: auth,
          child: _buildProviderScreen(isCompany: false),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('LED 스포트라이트'));
      await tester.pumpAndSettle();

      final screen = tester.widget<OrderStatusScreen>(
        find.byType(OrderStatusScreen),
      );
      expect(screen.orderId, 2);
    });

    testWidgets('기업 회원 화면 로드 시 상단에 QR 스캔 버튼이 표시된다', (tester) async {
      await tester.pumpWidget(_buildProviderScreen(isCompany: true));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.qr_code_scanner), findsOneWidget);
      expect(find.text('(주)그린전시'), findsOneWidget);
      expect(find.text('기업 회원'), findsOneWidget);
    });

    testWidgets('기업 회원이 QR 스캔 버튼을 누르면 판매자 QR 확인 화면이 열린다', (tester) async {
      // QR 확인 화면은 로그인 정보(AuthProvider)를 읽는다
      final auth = AuthProvider()
        ..setMember(
          memberType: MemberType.company,
          memberId: 1,
          name: '(주)그린전시',
        );
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: auth,
          child: _buildProviderScreen(isCompany: true),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.qr_code_scanner));
      await tester.pumpAndSettle();

      expect(find.byType(QrScanScreen), findsOneWidget);
    });

    testWidgets('주문 목록이 비어 있으면 EmptyOrdersWidget이 표시된다', (tester) async {
      await tester.pumpWidget(
        _buildProviderScreen(isCompany: false, orders: const []),
      );
      await tester.pumpAndSettle();

      expect(find.text('총 0건'), findsOneWidget);
      expect(find.byType(EmptyOrdersWidget), findsOneWidget);
      expect(find.text('아직 주문 내역이 없어요'), findsOneWidget);
    });

    testWidgets('로그아웃 버튼 클릭 시 확인 다이얼로그가 뜬다', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_buildProviderScreen(isCompany: false));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(OutlinedButton, '로그아웃'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('로그아웃 하시겠습니까?'), findsOneWidget);
      expect(find.text('취소'), findsOneWidget);
    });
  });
}
