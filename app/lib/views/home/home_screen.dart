import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../models/home_texts.dart';
import '../../models/material.dart';
import 'home_widgets.dart';

/// 앱 홈 (자재 목록). 로그인하면 처음 보이는 아래 탭의 홈. (앱 홈 PRD 3장, 4장)
/// Figma: docs/figma/home.png
/// 3단계: 글자는 HomeTexts, 카드는 MaterialItem. 아직 예시 자재로 보여 주고, 불러오기·새로고침·1초 갱신은 4단계에서.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const double _sidePadding = 16;

  /// 검색창·카테고리·카드를 누르면 "준비 중" (PRD 3-d, 3-g)
  void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(HomeTexts.comingSoon),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    void comingSoon() => _showComingSoon(context);
    final now = DateTime.now();

    // 3단계 예시 자재 (Figma 값). 4단계에서 더미 자재 목록(HomeService)으로 바꾼다.
    final examples = [
      _example(
        1,
        '목재',
        'MDF 합판 패널',
        24,
        180,
        'A',
        price: 264000,
        origin: 480000,
      ),
      _example(
        2,
        '금속',
        '알루미늄 트러스',
        12,
        120,
        null,
        price: 726000,
        origin: 1320000,
      ),
      _example(
        3,
        '가전',
        '전시용 냉장고',
        2,
        90,
        'B',
        price: 120000,
        start: 250000,
        deadline: now.add(const Duration(hours: 5)),
      ),
      _example(
        4,
        '가전',
        'LED 스포트라이트',
        12,
        6,
        'A',
        price: 85000,
        start: 180000,
        deadline: now.add(const Duration(days: 20)),
      ),
    ];
    // 정가 / 타임세일 두 구역으로 나눈다
    final fixed = examples.where((m) => m.timesale == null).toList();
    final timesale = examples.where((m) => m.timesale != null).toList();

    Widget card(MaterialItem item) =>
        HomeMaterialCard(item: item, now: now, onTap: comingSoon);

    return RefreshIndicator(
      // 4단계: 아래로 당기면 목록을 새로 불러온다
      onRefresh: () async {},
      child: ListView(
        padding: const EdgeInsets.fromLTRB(_sidePadding, 12, _sidePadding, 24),
        children: [
          _SearchBar(onTap: comingSoon),
          const HomeSectionTitle(
            title: HomeTexts.fixedTitle,
            subtitle: HomeTexts.fixedSubtitle,
          ),
          HomeCardRow(
            key: const Key('home_fixed_row'),
            cards: [for (final item in fixed) card(item)],
          ),
          const HomeSectionTitle(
            title: HomeTexts.timesaleTitle,
            subtitle: HomeTexts.timesaleSubtitle,
          ),
          HomeCardRow(
            key: const Key('home_timesale_row'),
            cards: [for (final item in timesale) card(item)],
          ),
          HomeSectionTitle(
            title: HomeTexts.categoryTitle,
            subtitle: HomeTexts.categoryMore,
            onSubtitleTap: comingSoon,
          ),
          HomeCategoryRow(
            categories: MaterialCategory.all,
            onTap: (_) => comingSoon(),
          ),
        ],
      ),
    );
  }

  /// 3단계 예시 자재 하나. [deadline]이 있으면 타임세일, 없으면 정가.
  static MaterialItem _example(
    int id,
    String category,
    String name,
    int quantity,
    double weightKg,
    String? grade, {
    required int price,
    int? origin,
    int? start,
    DateTime? deadline,
  }) {
    final isTimesale = deadline != null;
    return MaterialItem(
      materialId: id,
      name: name,
      category: category,
      conditionGrade: grade,
      saleType: isTimesale ? SaleType.timesale : SaleType.fixed,
      quantity: quantity,
      weightKg: weightKg,
      originPrice: origin,
      price: isTimesale ? null : price,
      currentPrice: price,
      photoUrl: null,
      pickupLocation: 'KINTEX',
      sellerId: 1,
      sellerName: '(주)그린전시',
      timesale: isTimesale
          ? MaterialTimesale(
              startPrice: start!,
              minPrice: 0,
              dropPerHour: 1000,
              startAt: deadline.subtract(const Duration(days: 30)),
              deadline: deadline,
              isEnded: false,
            )
          : null,
    );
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
