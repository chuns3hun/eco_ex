import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/app_format.dart';
import '../../core/app_theme.dart';
import '../../models/detail_texts.dart';
import '../../models/material.dart';
import '../../models/seller_profile.dart';
import '../order/order_payment_screen.dart';
import '../review/seller_profile_screen.dart';
import 'detail_widgets.dart';

/// 상품 상세 본문 뷰 (Figma: docs/figma/detail_2.png)
class DetailBody extends StatelessWidget {
  const DetailBody({
    super.key,
    required this.materialId,
    required this.item,
    required this.seller,
    this.sellerError,
    required this.slots,
    required this.canBuy,
    required this.isMyMaterial,
  });

  final int materialId;
  final MaterialItem item;
  final SellerProfile? seller;
  final String? sellerError;
  final List<PickupSlot> slots;
  final bool canBuy;
  final bool isMyMaterial;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isTimesale = item.saleType == SaleType.timesale;

    // 바탕은 테마 바탕색(흰색)을 그대로 쓴다 (홈·검색과 같게)
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          DetailTexts.appBarTitle,
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                DetailTexts.brandName,
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _buildPhoto(context, item.photoUrl),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTagsRow(context, item),
                const SizedBox(height: 10),
                Text(
                  item.name,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  DetailTexts.spec(item.quantity, item.weightKg),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        item.pickupLocation,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 32),
                _buildPriceSection(context, item, isTimesale),
                const Divider(height: 32),
                SellerProfileCard(
                  profile: seller,
                  errorMessage: sellerError,
                  onTap: seller != null
                      ? () => _openSeller(context, seller!)
                      : null,
                ),
                const Divider(height: 32),
                Text(
                  DetailTexts.pickupSectionTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                PickupSlotChips(slots: slots),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  /// 판매자 카드를 누르면 판매자 프로필 화면(후기·판매자 프로필)으로 간다
  void _openSeller(BuildContext context, SellerProfile seller) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SellerProfileScreen(
          companyId: seller.companyId,
          companyName: seller.companyName,
        ),
      ),
    );
  }

  Widget _buildPhoto(BuildContext context, String? url) {
    final theme = Theme.of(context);
    Widget placeholder() => Center(
      child: Icon(
        Icons.broken_image_outlined,
        size: 64,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: Container(
        color: theme.colorScheme.surfaceContainerHighest,
        child: url == null || url.isEmpty
            ? Center(
                child: Icon(
                  Icons.image_outlined,
                  size: 64,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              )
            : url.startsWith('http')
            ? Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => placeholder(),
              )
            : Image.file(
                File(url),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => placeholder(),
              ),
      ),
    );
  }

  Widget _buildTagsRow(BuildContext context, MaterialItem item) {
    final theme = Theme.of(context);
    final isFixed = item.saleType == SaleType.fixed;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Chip(
          label: Text(MaterialCategory.chipLabel(item.category)),
          padding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
        ),
        Chip(
          label: Text(
            isFixed ? DetailTexts.fixedBadge : DetailTexts.timesaleBadge,
          ),
          backgroundColor: isFixed
              ? theme.colorScheme.secondaryContainer
              : theme.colorScheme.tertiaryContainer,
          side: BorderSide.none,
          padding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
        ),
        ConditionGradeBadge(grade: item.conditionGrade),
      ],
    );
  }

  Widget _buildPriceSection(
    BuildContext context,
    MaterialItem item,
    bool isTimesale,
  ) {
    final theme = Theme.of(context);
    final price = isTimesale
        ? (item.currentPrice ?? item.price ?? 0)
        : (item.price ?? 0);
    final strikePrice = item.strikePrice; // 홈 카드와 같은 규칙

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isTimesale
              ? DetailTexts.timesalePriceLabel
              : DetailTexts.fixedPriceLabel,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              AppFormat.won(price),
              style: theme.textTheme.headlineMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (strikePrice != null) ...[
              const SizedBox(width: 8),
              Text(
                AppFormat.won(strikePrice),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Text(
          isTimesale
              ? DetailTexts.timesalePriceDesc
              : DetailTexts.fixedPriceDesc,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (isTimesale && item.timesale != null) ...[
          const SizedBox(height: 14),
          TimesalePriceChart(timesale: item.timesale!, currentPrice: price),
        ],
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    final theme = Theme.of(context);
    final buttonText = isMyMaterial
        ? DetailTexts.myMaterialButton
        : item.quantity <= 0
        ? DetailTexts.soldOutButton
        : (item.timesale?.isEnded ?? false)
        ? DetailTexts.endedButton
        : DetailTexts.buyButton;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              DetailTexts.bottomNotice,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: AppTheme.buttonHeight,
              child: FilledButton(
                onPressed: canBuy
                    ? () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                OrderPaymentScreen(materialId: materialId),
                          ),
                        );
                      }
                    : null,
                child: Text(
                  buttonText,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
