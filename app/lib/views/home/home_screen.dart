import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/formatters.dart';
import '../../features/home/home_provider.dart';
import '../../models/material_item.dart';
import 'home_widgets.dart';

/// 앱 홈 (자재 목록) 화면
/// - 위: 검색창 (검색 화면은 다음 작업이라 누르면 "준비 중" 안내)
/// - 전시 자재(정가)·전시장 소품(타임세일) 구역: 카드 2개 너비로 보이고 옆으로 밀어서 본다
/// - 아래: 자재 카테고리 아이콘 줄
/// - 목록은 HomeProvider가 GET /materials/ 로 받아 온다. 아래로 당기면 새로고침
/// - 1초 타이머로 타임세일 남은 시간을 갱신한다. (화면이 사라지면 타이머도 정리)
/// Figma에 있지만 데이터가 없는 장소 선택·알림·전시 배너·검수 배너는 넣지 않았다.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime _now = Formatters.nowKst();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // 1초마다 지금 시각을 바꿔 카드의 남은 시간을 다시 그린다.
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _timer?.cancel(); // 화면이 사라지면 타이머를 꼭 멈춘다. (안 멈추면 계속 돌며 메모리를 쓴다)
    super.dispose();
  }

  /// 화면에 보이는 남은 시간 글자가 실제로 바뀔 때만 다시 그린다.
  /// (모든 타임세일이 "D-20"처럼 하루 이상 남았으면 매초 다시 그릴 필요가 없다)
  void _tick() {
    final now = Formatters.nowKst();
    final timesale = context.read<HomeProvider>().timesaleItems;
    final changed = timesale.any((m) {
      final deadline = m.timesale?.deadline;
      if (deadline == null) return false;
      return Formatters.remaining(deadline, now) !=
          Formatters.remaining(deadline, _now);
    });
    if (changed) {
      setState(() => _now = now);
    } else {
      _now = now;
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _showPreparing() => _showMessage('검색 화면은 준비 중이에요.');

  Future<void> _refresh() async {
    final home = context.read<HomeProvider>();
    final ok = await home.refresh();
    if (!ok && mounted) {
      _showMessage('새로고침하지 못했어요. ${home.errorMessage ?? ''}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final home = context.watch<HomeProvider>();

    return Scaffold(
      backgroundColor: AppColors.primaryLight,
      body: SafeArea(
        bottom: false, // 아래는 탭 바가 있으므로 위쪽만 피한다
        child: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: HomeSearchBox(onTap: _showPreparing),
            ),
            Expanded(
              child: switch (home.status) {
                HomeStatus.loading => const Center(
                  child: CircularProgressIndicator(),
                ),
                HomeStatus.error => _ErrorView(
                  message: home.errorMessage,
                  onRetry: home.load,
                ),
                HomeStatus.loaded => _buildList(home),
              },
            ),
          ],
        ),
      ),
    );
  }

  /// 목록 (아래로 당기면 새로고침)
  Widget _buildList(HomeProvider home) {
    List<HomeCardData> cards(List<MaterialItem> items) => [
      for (final m in items) HomeCardData.fromMaterial(m),
    ];

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        // 목록이 짧아도 당겨서 새로고침이 되도록 항상 스크롤 가능하게 한다.
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (home.items.isEmpty)
            const _EmptyMessage('아직 판매 중인 자재가 없어요.', large: true)
          else ...[
            const HomeSectionHeader(title: '전시 자재', subtitle: '고정가 자재'),
            if (home.fixedItems.isEmpty)
              const _EmptyMessage('판매 중인 전시 자재가 없어요.')
            else
              HomeCardRow(items: cards(home.fixedItems), now: _now),
            const HomeSectionHeader(title: '전시장 소품', subtitle: 'D-Day 타임세일'),
            if (home.timesaleItems.isEmpty)
              const _EmptyMessage('판매 중인 전시장 소품이 없어요.')
            else
              HomeCardRow(items: cards(home.timesaleItems), now: _now),
          ],
          HomeSectionHeader(
            title: '자재 카테고리',
            subtitle: '전체보기',
            onSubtitleTap: _showPreparing,
          ),
          HomeCategoryShortcuts(onTap: (_) => _showPreparing()),
        ],
      ),
    );
  }
}

/// 빈 목록 안내
class _EmptyMessage extends StatelessWidget {
  const _EmptyMessage(this.text, {this.large = false});

  final String text;
  final bool large; // 목록 전체가 비었을 때는 크게

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: large ? 48 : 12),
      child: Text(
        text,
        textAlign: large ? TextAlign.center : TextAlign.start,
        style: TextStyle(
          fontSize: large ? 15 : 13,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

/// 처음 불러오기 실패: 안내 + "다시 시도"
class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String? message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 40,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: 12),
            const Text(
              '자재 목록을 불러오지 못했어요.',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('다시 시도')),
          ],
        ),
      ),
    );
  }
}
