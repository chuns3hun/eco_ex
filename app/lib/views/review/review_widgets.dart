import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../models/review_texts.dart';

/// 별점 표시 및 터치 선택 위젯. (docs/figma/review.png, seller_profile.png)
class RatingStarsWidget extends StatelessWidget {
  const RatingStarsWidget({
    super.key,
    required this.rating,
    this.onChanged,
    this.starSize = 24,
    this.readOnly = false,
  });

  /// 현재 별점 (1~5)
  final int rating;

  /// 별점 변경 시 콜백 (readOnly가 false일 때만 동작)
  final ValueChanged<int>? onChanged;

  /// 별 아이콘 크기
  final double starSize;

  /// 읽기 전용 여부
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final starIndex = index + 1;
        final isFilled = starIndex <= rating;
        final icon = isFilled ? Icons.star_rounded : Icons.star_outline_rounded;
        final starColor = isFilled
            ? AppTheme.primary
            : Theme.of(context).colorScheme.outlineVariant;

        final star = Icon(icon, size: starSize, color: starColor);

        if (readOnly) return star;

        return GestureDetector(
          onTap: () => onChanged?.call(starIndex),
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: star,
          ),
        );
      }),
    );
  }
}

/// 판매자 프로필 카드 위젯. (docs/figma/seller_profile.png)
class SellerProfileCard extends StatelessWidget {
  const SellerProfileCard({
    super.key,
    required this.companyName,
    required this.industry,
    required this.salesCount,
    required this.reviewCount,
    this.ratingAverage,
  });

  final String companyName;
  final String industry;
  final int salesCount;
  final int reviewCount;
  final double? ratingAverage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 상단: 아바타 아이콘 + 기업 상호명 + 업종
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                ),
                child: Icon(
                  Icons.eco,
                  color: colorScheme.onPrimary,
                  size: 30,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      companyName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      industry,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Divider(color: colorScheme.outlineVariant, height: 1),
          const SizedBox(height: 18),
          // 하단: 누적 판매 | 구매 후기 & 평점
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ReviewTexts.accumulatedSales,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      ReviewTexts.salesCount(salesCount),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                height: 40,
                width: 1,
                color: colorScheme.outlineVariant,
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ReviewTexts.reviewCountLabel(reviewCount),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (ratingAverage != null)
                      Row(
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: AppTheme.primary,
                            size: 22,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            ReviewTexts.ratingScore(ratingAverage!),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: AppTheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      )
                    else
                      Text(
                        ReviewTexts.noRating,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 후기 카드 위젯. (docs/figma/seller_profile.png)
class ReviewCard extends StatelessWidget {
  const ReviewCard({
    super.key,
    required this.buyerName,
    required this.createdAt,
    required this.rating,
    required this.content,
    required this.materialName,
  });

  final String buyerName;
  final String createdAt;
  final int rating;
  final String content;
  final String materialName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. 작성자 이름 + 작성일시
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                buyerName,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                createdAt,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // 2. 별점
          RatingStarsWidget(
            rating: rating,
            starSize: 18,
            readOnly: true,
          ),
          const SizedBox(height: 10),
          // 3. 후기 내용 (비어 있지 않을 때만)
          if (content.isNotEmpty) ...[
            Text(
              content,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
          ],
          // 4. 구매 상품 알약 태그
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colorScheme.outlineVariant),
            ),
            child: Text(
              '${ReviewTexts.purchasedItemPrefix} · $materialName',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 후기가 없을 때 표시하는 빈 상태 안내 위젯
class EmptyReviewsWidget extends StatelessWidget {
  const EmptyReviewsWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.rate_review_outlined,
              size: 48,
              color: colorScheme.outlineVariant,
            ),
            const SizedBox(height: 12),
            Text(
              ReviewTexts.emptyReviews,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
