import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../features/home/home_provider.dart';
import '../../features/home/home_service.dart';
import '../../models/common_texts.dart';
import '../../models/home_texts.dart';
import '../../models/material.dart';
import '../../models/search_texts.dart';
import '../detail/material_detail_screen.dart';
import '../search/search_screen.dart';
import 'home_widgets.dart';

/// 앱 홈 (자재 목록). 로그인하면 처음 보이는 아래 탭의 홈. (앱 홈 PRD 3장, 4장)
/// Figma: docs/figma/home.png
/// 글자는 HomeTexts, 상태와 불러오기는 HomeProvider, 자재는 HomeService가 가져온다.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.homeService, this.now});

  /// 테스트에서 바꿔 끼운다. 없으면 기본 HomeService
  final HomeService? homeService;

  /// 지금 시각 (테스트에서 정할 수 있다). 없으면 DateTime.now
  final DateTime Function()? now;

  @override
  Widget build(BuildContext context) {
    // 화면이 생길 때 한 번 불러온다 (PRD 10-20)
    return ChangeNotifierProvider<HomeProvider>(
      create: (_) =>
          HomeProvider(service: homeService ?? HomeService(now: now))..load(),
      child: _HomeView(now: now ?? DateTime.now),
    );
  }
}

class _HomeView extends StatefulWidget {
  const _HomeView({required this.now});

  final DateTime Function() now;

  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView> {
  static const double _sidePadding = 16;
  static const double _messageGap = 48;

  /// 1초 타이머 하나 (PRD 10-22). 24시간 미만 남은 타임세일이 있을 때만 다시 그린다.
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (context.read<HomeProvider>().hasCountdown(widget.now())) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel(); // 화면이 사라지면 타이머를 멈춘다
    super.dispose();
  }

  /// 새로고침 실패 등 안내 문구를 아래에 잠깐 띄운다
  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  /// 당겨서 새로고침. 실패하면 목록은 그대로 두고 안내만 (PRD 3-e, 3-i)
  Future<void> _onRefresh() async {
    final error = await context.read<HomeProvider>().refresh();
    if (error != null && mounted) _showMessage(error);
  }

  void _openDetail(int materialId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MaterialDetailScreen(materialId: materialId),
      ),
    );
  }

  /// 자재 검색 화면 열기. 카테고리를 안 주면 '전체'로 연다.
  void _openSearch([String category = SearchTexts.categoryAll]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SearchScreen(initialCategory: category),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HomeProvider>();
    final now = widget.now();

    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: ListView(
        // 목록이 짧아도 당길 수 있게
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(_sidePadding, 12, _sidePadding, 24),
        children: [
          _SearchBar(onTap: _openSearch),
          ..._materialSections(provider, now),
          HomeSectionTitle(
            title: HomeTexts.categoryTitle,
            subtitle: HomeTexts.categoryMore,
            onSubtitleTap: _openSearch,
          ),
          HomeCategoryRow(categories: MaterialCategory.all, onTap: _openSearch),
        ],
      ),
    );
  }

  /// 두 구역 자리: 처음 로딩 / 처음 불러오기 실패 / 모두 빔 / 두 구역 (PRD 3-i)
  List<Widget> _materialSections(HomeProvider provider, DateTime now) {
    if (!provider.hasLoaded) {
      final error = provider.error;
      if (provider.isLoading || error == null) {
        return [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: _messageGap),
            child: Center(child: CircularProgressIndicator()),
          ),
        ];
      }
      return [
        HomeMessage(
          key: const Key('home_error'),
          icon: Icons.wifi_off_outlined,
          text: error,
          buttonText: CommonTexts.retry,
          onButton: provider.load,
        ),
      ];
    }

    final fixed = provider.fixedItems;
    final timesale = provider.timesaleItems;
    if (fixed.isEmpty && timesale.isEmpty) {
      return [
        const HomeMessage(
          key: Key('home_empty'),
          icon: Icons.inventory_2_outlined,
          text: HomeTexts.emptyAll,
        ),
      ];
    }

    Widget row(String key, List<MaterialItem> items, String emptyText) {
      if (items.isEmpty) return HomeMessage(text: emptyText);
      return HomeCardRow(
        key: Key(key),
        cards: [
          for (final item in items)
            HomeMaterialCard(
              item: item,
              now: now,
              onTap: () => _openDetail(item.materialId),
            ),
        ],
      );
    }

    return [
      const HomeSectionTitle(
        title: HomeTexts.fixedTitle,
        subtitle: HomeTexts.fixedSubtitle,
      ),
      row('home_fixed_row', fixed, HomeTexts.emptyFixed),
      const HomeSectionTitle(
        title: HomeTexts.timesaleTitle,
        subtitle: HomeTexts.timesaleSubtitle,
      ),
      row('home_timesale_row', timesale, HomeTexts.emptyTimesale),
    ];
  }
}

/// 검색창 (모양만): 돋보기 + "자재명 검색" + 오른쪽 필터 아이콘 (PRD 3-g)
class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final radius = BorderRadius.circular(AppTheme.radius);
    return InkWell(
      key: const Key('home_search'),
      onTap: onTap,
      borderRadius: radius,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Row(
          children: [
            Icon(Icons.search, color: colors.onSurfaceVariant),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                HomeTexts.searchHint,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            Icon(Icons.tune, color: colors.primary),
          ],
        ),
      ),
    );
  }
}
