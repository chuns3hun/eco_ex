import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../models/sell_texts.dart';
import 'home_widgets.dart';

/// 앱 홈 (자재 목록). 로그인하면 처음 보이는 아래 탭의 홈. (앱 홈 PRD 3장, 4장)
/// Figma: docs/figma/home.png
/// 2단계(레이아웃): 예시 카드로 모양만 보여 준다. 불러오기·새로고침·남은 시간은 4단계에서.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const double _sidePadding = 16;

  // 화면 글자: 3단계에서 models/home_texts.dart로 옮긴다
  static const String _searchHint = '자재명 검색';
  static const String _fixedTitle = '전시 자재';
  static const String _fixedSubtitle = '고정가 자재';
  static const String _timesaleTitle = '전시장 소품';
  static const String _timesaleSubtitle = 'D-Day 타임세일';
  static const String _categoryTitle = '자재 카테고리';
  static const String _categoryMore = '전체보기';
  static const String _fixedBadge = '고정가';
  static const String _comingSoon = '준비 중인 기능이에요';

  /// 검색창·카테고리·카드를 누르면 "준비 중" (PRD 3-d, 3-g)
  void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(_comingSoon),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    void comingSoon() => _showComingSoon(context);

    // 2단계 예시 카드 (Figma 값). 4단계에서 더미 자재 목록으로 바꾼다.
    final fixedCards = [
      _example(
        '목재',
        'MDF 합판 패널',
        '24개 · 180kg · A급',
        '264,000원',
        '480,000원',
        HomeBadgeKind.fixed,
        _fixedBadge,
        comingSoon,
      ),
      _example(
        '금속',
        '알루미늄 트러스',
        '12개 · 120kg · 등급 분석 전',
        '726,000원',
        '1,320,000원',
        HomeBadgeKind.fixed,
        _fixedBadge,
        comingSoon,
      ),
    ];
    final timesaleCards = [
      _example(
        '가전',
        '전시용 냉장고',
        '2개 · 90kg · B급',
        '120,000원',
        '250,000원',
        HomeBadgeKind.timesale,
        '05:00:00',
        comingSoon,
      ),
      _example(
        '가전',
        'LED 스포트라이트',
        '12개 · 6kg · A급',
        '85,000원',
        '180,000원',
        HomeBadgeKind.timesale,
        'D-20',
        comingSoon,
      ),
    ];

    return RefreshIndicator(
      // 4단계: 아래로 당기면 목록을 새로 불러온다
      onRefresh: () async {},
      child: ListView(
        padding: const EdgeInsets.fromLTRB(_sidePadding, 12, _sidePadding, 24),
        children: [
          _SearchBar(onTap: comingSoon),
          const HomeSectionTitle(title: _fixedTitle, subtitle: _fixedSubtitle),
          HomeCardRow(key: const Key('home_fixed_row'), cards: fixedCards),
          const HomeSectionTitle(
            title: _timesaleTitle,
            subtitle: _timesaleSubtitle,
          ),
          HomeCardRow(
            key: const Key('home_timesale_row'),
            cards: timesaleCards,
          ),
          HomeSectionTitle(
            title: _categoryTitle,
            subtitle: _categoryMore,
            onSubtitleTap: comingSoon,
          ),
          HomeCategoryRow(
            categories: SellTexts.categories,
            onTap: (_) => comingSoon(),
          ),
        ],
      ),
    );
  }

  static Widget _example(
    String category,
    String name,
    String info,
    String price,
    String strike,
    HomeBadgeKind kind,
    String badge,
    VoidCallback onTap,
  ) => HomeMaterialCard(
    photoUrl: null,
    category: category,
    name: name,
    info: info,
    price: price,
    strikePrice: strike,
    badgeKind: kind,
    badgeText: badge,
    onTap: onTap,
  );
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
                HomeScreen._searchHint,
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
