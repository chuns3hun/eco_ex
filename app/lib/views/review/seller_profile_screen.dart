import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../features/review/review_provider.dart';
import '../../models/common_texts.dart';
import '../../models/review_texts.dart';
import 'review_widgets.dart';
import 'seller_materials_screen.dart';

/// 판매자 프로필 화면. (docs/figma/seller_profile.png, PRD 3-b)
/// 상품 상세, 주문 상세 등에서 판매자 상호명을 누르면 열린다.
class SellerProfileScreen extends StatelessWidget {
  const SellerProfileScreen({
    super.key,
    required this.companyId,
    required this.companyName,
    this.provider,
  });

  final int companyId;
  final String companyName;

  /// 테스트 등에서 주입받을 Provider
  final ReviewProvider? provider;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ReviewProvider>(
      create: (_) =>
          (provider ?? ReviewProvider())..loadSellerProfile(companyId),
      child: _SellerProfileView(companyId: companyId, companyName: companyName),
    );
  }
}

class _SellerProfileView extends StatelessWidget {
  const _SellerProfileView({
    required this.companyId,
    required this.companyName,
  });

  final int companyId;
  final String companyName;

  void _openSellerMaterials(BuildContext context, int sellingCount) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SellerMaterialsScreen(
          companyId: companyId,
          companyName: companyName,
          sellingCount: sellingCount,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final provider = context.watch<ReviewProvider>();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(ReviewTexts.sellerProfileTitle),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                ReviewTexts.logoText,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: AppTheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
      body: _buildBody(context, provider, theme, colorScheme),
      // 하단 고정 버튼: 판매 상품 N개 보기
      bottomNavigationBar: provider.seller == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: FilledButton(
                  onPressed: () => _openSellerMaterials(
                    context,
                    provider.seller!.sellingCount,
                  ),
                  child: Text(
                    ReviewTexts.viewSellerMaterialsButton(
                      provider.seller!.sellingCount,
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ReviewProvider provider,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    if (provider.isLoading && provider.seller == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primary),
      );
    }

    if (provider.errorMessage != null && provider.seller == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              provider.errorMessage!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => provider.loadSellerProfile(companyId),
              child: const Text(CommonTexts.retry),
            ),
          ],
        ),
      );
    }

    final seller = provider.seller;
    final reviews = provider.reviews;

    return RefreshIndicator(
      color: AppTheme.primary,
      onRefresh: () async {
        final error = await provider.refresh(companyId);
        if (error != null && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error), behavior: SnackBarBehavior.floating),
          );
        }
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. 판매자 프로필 요약 카드
            if (seller != null)
              SellerProfileCard(
                companyName: seller.companyName,
                industry: seller.industry ?? '',
                salesCount: seller.salesCount,
                reviewCount: seller.reviewCount,
                ratingAverage: seller.ratingAverage,
              ),
            const SizedBox(height: 24),

            // 2. 구매 후기 섹션 헤더 (구매 후기 N)
            Text(
              seller != null
                  ? ReviewTexts.reviewSectionHeader(seller.reviewCount)
                  : ReviewTexts.purchaseReviews,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            // 3. 후기 목록 or 빈 상태
            if (reviews.isEmpty)
              const EmptyReviewsWidget()
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: reviews.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final review = reviews[index];
                  return ReviewCard(
                    buyerName: review.buyerName,
                    createdAt: review.createdAtFormatted,
                    rating: review.rating,
                    content: review.content,
                    materialName: review.materialName,
                  );
                },
              ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}
