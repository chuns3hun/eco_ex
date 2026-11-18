import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../features/auth/auth_provider.dart';
import '../../models/order_item.dart';
import 'mypage_widgets.dart';

/// 더미용 임시 주문 모델 (2단계 레이아웃용)
class MypageSampleOrder {
  const MypageSampleOrder({
    required this.materialName,
    required this.quantity,
    required this.orderPrice,
    required this.orderedAt,
    required this.status,
    this.photoUrl,
  });

  final String materialName;
  final int quantity;
  final int orderPrice;
  final DateTime orderedAt;
  final OrderStatus status;
  final String? photoUrl;
}

/// 마이페이지 화면. (docs/figma/mypage.png, PRD 9장)
class MypageScreen extends StatefulWidget {
  const MypageScreen({
    super.key,
    this.isCompanyOverride,
    this.sampleOrders,
    this.onTapOrder,
    this.onTapQrScan,
    this.onLogoutConfirmed,
  });

  /// 테스트 또는 미리보기용 기업 회원 여부 오버라이드
  final bool? isCompanyOverride;

  /// 테스트용 샘플 주문 목록 (미지정 시 기본 3건의 샘플 제공)
  final List<MypageSampleOrder>? sampleOrders;

  /// 주문 카드 탭 콜백
  final ValueChanged<MypageSampleOrder>? onTapOrder;

  /// QR 스캔 버튼 탭 콜백
  final VoidCallback? onTapQrScan;

  /// 로그아웃 확인 콜백
  final VoidCallback? onLogoutConfirmed;

  @override
  State<MypageScreen> createState() => _MypageScreenState();
}

class _MypageScreenState extends State<MypageScreen> {
  late List<MypageSampleOrder> _orders;

  @override
  void initState() {
    super.initState();
    _orders = widget.sampleOrders ?? _defaultSampleOrders();
  }

  static List<MypageSampleOrder> _defaultSampleOrders() {
    final now = DateTime.now();
    return [
      MypageSampleOrder(
        materialName: '알루미늄 트러스 300각',
        quantity: 12,
        orderPrice: 726000,
        orderedAt: now.subtract(const Duration(hours: 2)),
        status: OrderStatus.waiting,
        photoUrl: null,
      ),
      MypageSampleOrder(
        materialName: 'LED 스포트라이트',
        quantity: 4,
        orderPrice: 340000,
        orderedAt: now.subtract(const Duration(days: 1)),
        status: OrderStatus.pickingUp,
        photoUrl: null,
      ),
      MypageSampleOrder(
        materialName: '화이트 라운지 체어',
        quantity: 2,
        orderPrice: 120000,
        orderedAt: now.subtract(const Duration(days: 3)),
        status: OrderStatus.completed,
        photoUrl: null,
      ),
    ];
  }

  bool _resolveIsCompany(BuildContext context) {
    if (widget.isCompanyOverride != null) return widget.isCompanyOverride!;
    try {
      return context.watch<AuthProvider>().isCompany;
    } catch (_) {
      return false;
    }
  }

  Future<void> _handleLogout() async {
    final confirmed = await showLogoutConfirmDialog(context);
    if (confirmed == true && mounted) {
      if (widget.onLogoutConfirmed != null) {
        widget.onLogoutConfirmed!();
      } else {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('로그아웃 되었습니다.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    }
  }

  void _handleQrScan() {
    if (widget.onTapQrScan != null) {
      widget.onTapQrScan!();
    } else {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('QR 스캔 화면 (준비 중)'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  void _handleOrderTap(MypageSampleOrder order) {
    if (widget.onTapOrder != null) {
      widget.onTapOrder!(order);
    } else {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('${order.materialName} 주문 상태 화면 (준비 중)'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isCompany = _resolveIsCompany(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('마이페이지'),
        centerTitle: false,
        actions: [
          if (isCompany)
            IconButton(
              icon: const Icon(Icons.qr_code_scanner),
              tooltip: 'QR 스캔',
              onPressed: _handleQrScan,
            ),
        ],
      ),
      body: RefreshIndicator(
        color: AppTheme.primary,
        onRefresh: () async {
          await Future<void>.delayed(const Duration(milliseconds: 500));
        },
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          children: [
            // 1. 프로필 카드
            if (isCompany)
              const UserProfileCard(
                isCompany: true,
                name: '(주)그린전시',
                email: 'company@ecoex.com',
                managerName: '박대표',
                industry: '공간 · 인테리어 전시',
                businessNumber: '123-45-67890',
              )
            else
              const UserProfileCard(
                isCompany: false,
                name: '김문영',
                email: 'kim@example.com',
                interestRegion: '경기',
                interestCategory: '가구',
              ),
            const SizedBox(height: 24),

            // 2. 내 주문 내역 헤더
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '내 주문 내역',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '총 ${_orders.length}건',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 3. 내 주문 목록 or 빈 상태
            if (_orders.isEmpty)
              const EmptyOrdersWidget()
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _orders.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final order = _orders[index];
                  return MyOrderCard(
                    materialName: order.materialName,
                    quantity: order.quantity,
                    orderPrice: order.orderPrice,
                    orderedAt: order.orderedAt,
                    status: order.status,
                    photoUrl: order.photoUrl,
                    onTap: () => _handleOrderTap(order),
                  );
                },
              ),
            const SizedBox(height: 32),

            // 4. 하단 로그아웃 버튼
            OutlinedButton(
              onPressed: _handleLogout,
              style: OutlinedButton.styleFrom(
                foregroundColor: colorScheme.onSurfaceVariant,
                side: BorderSide(color: colorScheme.outlineVariant),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                ),
              ),
              child: const Text(
                '로그아웃',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
