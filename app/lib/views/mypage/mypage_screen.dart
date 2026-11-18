import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../features/auth/auth_provider.dart';
import '../../features/mypage/mypage_provider.dart';
import '../../models/member_type.dart';
import '../../models/mypage_texts.dart';
import '../../models/order_item.dart';
import '../../models/user_info.dart';
import '../login/login_screen.dart';
import 'mypage_widgets.dart';

/// 마이페이지 화면. (docs/figma/mypage.png, PRD 9장)
///
/// `ChangeNotifierProvider<MypageProvider>` 를 감싸서 만든다.
/// `MypageScreen.standalone()` 생성자를 쓰면 테스트에서 더미 오버라이드 가능.
class MypageScreen extends StatelessWidget {
  /// 실제 앱 진입점 — `AuthProvider` 를 `context` 에서 읽어서 `MypageProvider` 를 생성한다.
  const MypageScreen({super.key}) : provider = null;

  /// 테스트용 — 이미 생성된 `MypageProvider` 를 직접 주입한다.
  @visibleForTesting
  const MypageScreen.standalone({super.key, required this.provider});

  final MypageProvider? provider;

  @override
  Widget build(BuildContext context) {
    final p = provider;
    if (p != null) {
      return ChangeNotifierProvider<MypageProvider>.value(
        value: p,
        child: const _MypageView(),
      );
    }
    final auth = context.read<AuthProvider>();
    return ChangeNotifierProvider(
      create: (_) => MypageProvider(
        auth: auth,
        onLoggedOut: () => _goLogin(context),
      )..load(),
      child: const _MypageView(),
    );
  }

  static void _goLogin(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }
}

// ── 뷰 ────────────────────────────────────────────────────────────────────────

class _MypageView extends StatelessWidget {
  const _MypageView();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MypageProvider>();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(MypageTexts.title),
        centerTitle: false,
        actions: [
          if (provider.isCompany)
            IconButton(
              icon: const Icon(Icons.qr_code_scanner),
              tooltip: MypageTexts.qrScanTooltip,
              onPressed: () => _handleQrScan(context),
            ),
        ],
      ),
      body: _buildBody(context, provider),
    );
  }

  Widget _buildBody(BuildContext context, MypageProvider provider) {
    if (provider.loading && provider.profile == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && provider.profile == null) {
      return _ErrorView(
        message: provider.error!,
        onRetry: () => provider.load(),
      );
    }
    return _ContentView(provider: provider);
  }

  void _handleQrScan(BuildContext context) {
    // QR 스캔 화면은 별도 담당 (준비 중)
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

// ── 본문 (로드 성공 시) ───────────────────────────────────────────────────────

class _ContentView extends StatelessWidget {
  const _ContentView({required this.provider});

  final MypageProvider provider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final profile = provider.profile ?? _fallbackProfile(provider.isCompany);
    final orders = provider.orders;

    return RefreshIndicator(
      color: AppTheme.primary,
      onRefresh: () async {
        final err = await provider.refresh();
        if (err != null && context.mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(err),
                behavior: SnackBarBehavior.floating,
              ),
            );
        }
      },
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          // 1. 프로필 카드
          UserProfileCard(user: profile),
          const SizedBox(height: 24),

          // 2. 내 주문 내역 헤더
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                MypageTexts.ordersHeader,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                MypageTexts.orderCount(orders.length),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 3. 주문 목록 or 빈 상태
          if (orders.isEmpty)
            const EmptyOrdersWidget()
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: orders.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final order = orders[index];
                return MyOrderCard(
                  materialName: order.materialName,
                  quantity: order.quantity,
                  orderPrice: order.orderPrice,
                  orderedAt: order.orderedAt,
                  status: order.orderStatus,
                  photoUrl: order.photoUrl,
                  onTap: () => _handleOrderTap(context, order),
                );
              },
            ),
          const SizedBox(height: 32),

          // 4. 로그아웃 버튼
          OutlinedButton(
            onPressed: () => _handleLogout(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: colorScheme.onSurfaceVariant,
              side: BorderSide(color: colorScheme.outlineVariant),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.radius),
              ),
            ),
            child: const Text(
              MypageTexts.logout,
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Future<void> _handleLogout(BuildContext context) async {
    final confirmed = await showLogoutConfirmDialog(context);
    if (confirmed == true && context.mounted) {
      await context.read<MypageProvider>().logout();
    }
  }

  void _handleOrderTap(BuildContext context, OrderItem order) {
    // OrderStatusScreen 은 별도 담당 (준비 중)
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${order.materialName} 주문 상태 화면 (준비 중)'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  /// `profile` 이 null 일 때(로드 중 새로고침 등) 화면 깨짐 방지용 임시 값
  static UserInfo _fallbackProfile(bool isCompany) => UserInfo(
        memberType: isCompany ? MemberType.company : MemberType.individual,
        memberId: 0,
        name: '',
        email: '',
      );
}

// ── 에러 뷰 ───────────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline,
                size: 48, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.error),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text(MypageTexts.retry),
            ),
          ],
        ),
      ),
    );
  }
}
