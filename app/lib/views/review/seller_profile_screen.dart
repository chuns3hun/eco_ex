import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_format.dart';
import '../../core/app_theme.dart';
import '../../features/review/review_provider.dart';
import '../../models/review_texts.dart';
import 'review_modal.dart';
import 'review_widgets.dart';
import 'seller_materials_screen.dart';

/// 판매자 프로필 화면. (docs/figma/seller_profile.png, PRD 3-b)
/// 상품 상세, 주문 상세 등에서 판매자 상호명을 누르면 열린다.
class SellerProfileScreen extends StatelessWidget {
  const SellerProfileScreen({
    super.key,
    this.companyId = 1,
    this.companyName = '그린스테이지',
    this.provider,
  });

  final int companyId;
  final String companyName;

  /// 테스트 등에서 주입받을 Provider
  final ReviewProvider? provider;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ReviewProvider>(
      create: (_) => (provider ?? ReviewProvider())..loadSellerProfile(companyId),
      child: _SellerProfileView(
        companyId: companyId,
        companyName: companyName,
      ),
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

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  void _openReviewModal(BuildContext context, ReviewProvider provider) async {
    final seller = provider.seller;
    final name = seller?.companyName ?? companyName;

    final created = await ReviewModal.show(
      context,
      orderId: 142,
      companyId: companyId,
      companyName: name,
      materialName: '화이트 라운지 체어 · 4개 세트',
    );

    if (created == true && context.mounted) {
      _showMessage(context, ReviewTexts.reviewSubmitted);
      provider.refresh(companyId);
    }
  }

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
          // 후기 작성 모달 테스트 버튼
          IconButton(
            icon: const Icon(Icons.rate_review_outlined),
            tooltip: '후기 작성 모달',
            onPressed: () => _openReviewModal(context, provider),
          ),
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
              child: const Text(ReviewTexts.retryButton),
            ),
          ],
        ),
      );
    }

    final seller = provider.seller;
    if (seller == null) return const SizedBox.shrink();

    final reviews = provider.reviews;

    return RefreshIndicator(
      color: AppTheme.primary,
      onRefresh: () async {
        final error = await provider.refresh(companyId);
        if (error != null && context.mounted) {
          _showMessage(context, error);
        }
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. 판매자 프로필 카드
            SellerProfileCard(
              companyName: seller.companyName,
              industry: seller.industry ?? '전시 자재 공급',
              salesCount: seller.salesCount,
              reviewCount: seller.reviewCount,
              ratingAverage: seller.ratingAverage,
            ),
            const SizedBox(height: 24),

            // 2. 후기 섹션 제목 + 정렬
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  ReviewTexts.reviewSectionHeader(seller.reviewCount),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Row(
                  children: [
                    Text(
                      ReviewTexts.sortLatest,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Icon(
                      Icons.keyboard_arrow_down,
                      size: 18,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 3. 후기 카드 목록
            if (reviews.isEmpty)
              const EmptyReviewsWidget()
            else
              ...reviews.map(
                (review) => ReviewCard(
                  buyerName: review.buyerName,
                  createdAt: AppFormat.date(review.createdAt),
                  rating: review.rating,
                  content: review.content,
                  materialName: review.materialName,
                ),
              ),

            const SizedBox(height: 8),

            // 4. 하단 안내 문구
            Center(
              child: Text(
                ReviewTexts.reviewNotice,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
