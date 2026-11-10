import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/formatters.dart';
import '../../models/material_category.dart';
import '../../models/material_item.dart';
import '../../models/sale_type.dart';

/// 홈 화면을 이루는 작은 위젯들

/// 사진이 없거나 못 불러올 때 보여 주는 회색 상자
class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.border,
      child: const Icon(Icons.image_outlined, color: AppColors.textSecondary),
    );
  }
}

/// 타임세일 색 (Figma의 빨간 배지·남은 시간 칩)
const _timesaleRed = Color(0xFFE5484D);
const _timesaleRedLight = Color(0xFFFDEDEE);

/// 위쪽 검색창 모양. 누르면 검색 화면으로 가야 하지만, 검색 화면은 다음 작업이다.
class HomeSearchBox extends StatelessWidget {
  const HomeSearchBox({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: const Row(
          children: [
            Icon(Icons.search, color: AppColors.textSecondary, size: 20),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                '자재명 검색',
                style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
              ),
            ),
            Icon(Icons.tune, color: AppColors.primary, size: 20),
          ],
        ),
      ),
    );
  }
}

/// 구역 제목: "전시 자재  고정가 자재"처럼 굵은 제목 + 초록 보조 글씨
class HomeSectionHeader extends StatelessWidget {
  const HomeSectionHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.onSubtitleTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onSubtitleTap; // 예) "전체보기"

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onSubtitleTap,
            child: Text(
              subtitle,
              style: const TextStyle(fontSize: 12, color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

/// 카드에 보여 줄 값. 서버 모델(MaterialItem)에서 fromMaterial()로 만든다.
class HomeCardData {
  const HomeCardData({
    required this.materialId,
    required this.name,
    required this.categoryLabel,
    required this.spec,
    required this.price,
    required this.isTimesale,
    this.strikePrice,
    this.deadline,
    this.photoUrl,
  });

  final int materialId;
  final String name;
  final String categoryLabel;
  final String spec; // 예) "12개 · 84.5kg · 등급 분석 전"
  final String price; // 예) "726,000원"
  final String? strikePrice; // 취소선 가격 (없으면 표시 안 함)
  final bool isTimesale;
  final DateTime? deadline; // 타임세일 마감 (한국 시각). 남은 시간은 화면에서 매초 계산
  final String? photoUrl;

  /// 서버 자재 → 카드 값
  factory HomeCardData.fromMaterial(MaterialItem m) {
    final isTimesale = m.saleType == SaleType.timesale;
    final strike = Formatters.strikePrice(
      originPrice: m.originPrice,
      currentPrice: m.currentPrice,
      startPrice: isTimesale ? m.timesale?.startPrice : null,
    );
    return HomeCardData(
      materialId: m.materialId,
      name: m.name,
      categoryLabel: m.category?.label ?? '기타',
      spec:
          '${m.quantity}개 · ${Formatters.weightKg(m.weightKg)}kg · '
          '${Formatters.gradeLabel(m.conditionGrade)}',
      price: Formatters.won(m.currentPrice ?? 0),
      strikePrice: strike == null ? null : Formatters.won(strike),
      isTimesale: isTimesale,
      deadline: isTimesale ? m.timesale?.deadline : null,
      photoUrl: m.photoUrl,
    );
  }
}

/// 자재 카드 (Figma 홈의 카드 모양)
/// - 정가: 초록 카테고리 배지 + 초록 "고정가" 칩
/// - 타임세일: 빨간 카테고리 배지 + 빨간 남은 시간 칩 (마감이 지나면 회색 "마감")
class HomeMaterialCard extends StatelessWidget {
  const HomeMaterialCard({
    super.key,
    required this.data,
    required this.now,
    this.onTap,
  });

  final HomeCardData data;
  final DateTime now; // 지금 한국 시각 (화면의 1초 타이머가 바꿔 준다)
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final remaining = data.deadline == null
        ? null
        : Formatters.remaining(data.deadline!, now);
    final ended = remaining == '마감';
    final accent = ended
        ? AppColors.textSecondary
        : data.isTimesale
        ? _timesaleRed
        : AppColors.primary;
    final accentLight = ended
        ? AppColors.surface
        : data.isTimesale
        ? _timesaleRedLight
        : AppColors.primaryLight;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 사진 + 오른쪽 위 카테고리 배지
            SizedBox(
              height: 96,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // photo_url 사진. 없거나 못 불러오면 회색 상자
                  if (data.photoUrl == null)
                    const _PhotoPlaceholder()
                  else
                    Image.network(
                      data.photoUrl!,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, progress) =>
                          progress == null ? child : const _PhotoPlaceholder(),
                      errorBuilder: (_, _, _) => const _PhotoPlaceholder(),
                    ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        data.categoryLabel,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    data.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    data.spec,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        data.price,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      if (data.strikePrice != null) ...[
                        const SizedBox(width: 4),
                        // 좁으면 취소선 가격이 … 로 줄어든다.
                        Flexible(
                          child: Text(
                            data.strikePrice!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  // 아래 칩: 정가는 "고정가", 타임세일은 남은 시간
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: accentLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.schedule, size: 14, color: accent),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            data.isTimesale ? (remaining ?? '') : '고정가',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 한 구역의 카드 목록: 카드 2개 너비로 보이고 옆으로 밀어 나머지를 본다.
class HomeCardRow extends StatelessWidget {
  const HomeCardRow({
    super.key,
    required this.items,
    required this.now,
    this.onTapItem,
  });

  final List<HomeCardData> items;
  final DateTime now; // 남은 시간 계산용 지금 한국 시각
  final ValueChanged<HomeCardData>? onTapItem;

  static const cardHeight = 244.0;
  static const _gap = 12.0;
  static const _sidePadding = 16.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 화면에 카드 2개가 딱 들어가는 너비
        final cardWidth = (constraints.maxWidth - _sidePadding * 2 - _gap) / 2;
        return SizedBox(
          height: cardHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: _gap),
            itemBuilder: (context, index) => SizedBox(
              width: cardWidth,
              child: HomeMaterialCard(
                data: items[index],
                now: now,
                onTap: onTapItem == null
                    ? null
                    : () => onTapItem!(items[index]),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 맨 아래 "자재 카테고리" 아이콘 줄 (목재·금속·가전·가구·물류)
class HomeCategoryShortcuts extends StatelessWidget {
  const HomeCategoryShortcuts({super.key, required this.onTap});

  final ValueChanged<MaterialCategory> onTap;

  static const _icons = {
    MaterialCategory.wood: Icons.park_outlined,
    MaterialCategory.metal: Icons.construction_outlined,
    MaterialCategory.appliance: Icons.tv_outlined,
    MaterialCategory.furniture: Icons.chair_outlined,
    MaterialCategory.logistics: Icons.local_shipping_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (final category in MaterialCategory.values)
            Expanded(
              child: GestureDetector(
                onTap: () => onTap(category),
                child: Column(
                  children: [
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(_icons[category], color: AppColors.primary),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      category.label,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
