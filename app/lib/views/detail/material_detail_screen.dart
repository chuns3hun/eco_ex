import 'dart:io';
import 'package:flutter/material.dart';

import '../../core/app_format.dart';
import '../../features/sell/dummy_material_store.dart';
import '../../models/detail_texts.dart';
import '../../models/material.dart';
import '../../models/seller_profile.dart';
import 'detail_widgets.dart';

/// 상품 상세 화면 (Figma: docs/figma/detail_2.png)
class MaterialDetailScreen extends StatelessWidget {
  const MaterialDetailScreen({
    super.key,
    required this.materialId,
    this.dummyItem,
    this.dummySeller,
    this.dummySlots,
    this.onBuyPressed,
  });

  final int materialId;
  final MaterialItem? dummyItem;
  final SellerProfile? dummySeller;
  final List<PickupSlot>? dummySlots;
  final VoidCallback? onBuyPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final item = dummyItem ?? _findItem(materialId);
    final seller = dummySeller ?? _fallbackSeller(item?.sellerId ?? 1, item?.sellerName ?? DetailTexts.defaultSellerName);
    final slots = dummySlots ?? _findSlots(materialId);

    if (item == null) {
      return Scaffold(
        appBar: AppBar(title: const Text(DetailTexts.appBarTitle)),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.grey),
              const SizedBox(height: 12),
              const Text(DetailTexts.notFound),
              const SizedBox(height: 16),
              OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text(DetailTexts.backButton)),
            ],
          ),
        ),
      );
    }

    final isTimesale = item.saleType == SaleType.timesale;
    final isSoldOut = item.quantity <= 0;
    final isEnded = item.timesale?.isEnded ?? false;
    final canBuy = !isSoldOut && !isEnded;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(DetailTexts.appBarTitle, style: TextStyle(fontWeight: FontWeight.bold)),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                DetailTexts.brandName,
                style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _buildPhoto(item.photoUrl),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTagsRow(item),
                const SizedBox(height: 10),
                Text(item.name, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, fontSize: 22)),
                const SizedBox(height: 6),
                Text(DetailTexts.spec(item.quantity, item.weightKg),
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.location_on_outlined, size: 16, color: theme.colorScheme.primary),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(item.pickupLocation, style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500)),
                    ),
                  ],
                ),
                const Divider(height: 32),
                _buildPriceSection(context, item, isTimesale),
                const Divider(height: 32),
                SellerProfileCard(
                  profile: seller,
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text(DetailTexts.comingSoonSeller)),
                    );
                  },
                ),
                const Divider(height: 32),
                Text(DetailTexts.pickupSectionTitle, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                PickupSlotChips(slots: slots),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(context, canBuy, isSoldOut, isEnded),
    );
  }

  Widget _buildPhoto(String? url) {
    Widget placeholder() => const Center(child: Icon(Icons.broken_image_outlined, size: 64, color: Colors.grey));
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: Container(
        color: Colors.grey[200],
        child: url == null || url.isEmpty
            ? const Center(child: Icon(Icons.image_outlined, size: 64, color: Colors.grey))
            : url.startsWith('http')
                ? Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => placeholder())
                : Image.file(File(url), fit: BoxFit.cover, errorBuilder: (_, __, ___) => placeholder()),
      ),
    );
  }

  Widget _buildTagsRow(MaterialItem item) {
    final isFixed = item.saleType == SaleType.fixed;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Chip(label: Text(MaterialCategory.chipLabel(item.category)), padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
        Chip(
          label: Text(isFixed ? DetailTexts.fixedBadge : DetailTexts.timesaleBadge),
          backgroundColor: isFixed ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
          side: BorderSide.none,
          padding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
        ),
        ConditionGradeBadge(grade: item.conditionGrade),
      ],
    );
  }

  Widget _buildPriceSection(BuildContext context, MaterialItem item, bool isTimesale) {
    final theme = Theme.of(context);
    final price = isTimesale ? (item.currentPrice ?? item.price ?? 0) : (item.price ?? 0);
    final originPrice = item.originPrice;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(isTimesale ? DetailTexts.timesalePriceLabel : DetailTexts.fixedPriceLabel,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(AppFormat.won(price), style: theme.textTheme.headlineMedium?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
            if (originPrice != null && originPrice > price) ...[
              const SizedBox(width: 8),
              Text(AppFormat.won(originPrice), style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant, decoration: TextDecoration.lineThrough)),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Text(isTimesale ? DetailTexts.timesalePriceDesc : DetailTexts.fixedPriceDesc,
            style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey[600])),
        if (isTimesale && item.timesale != null) ...[
          const SizedBox(height: 14),
          TimesalePriceChart(
            startPrice: item.timesale!.startPrice,
            minPrice: item.timesale!.minPrice,
            currentPrice: price,
            startAt: item.timesale!.startAt,
            deadline: item.timesale!.deadline,
          ),
        ],
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context, bool canBuy, bool isSoldOut, bool isEnded) {
    final theme = Theme.of(context);
    String buttonText = DetailTexts.buyButton;
    if (isSoldOut) buttonText = DetailTexts.soldOutButton;
    if (isEnded) buttonText = DetailTexts.endedButton;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, -3))],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(DetailTexts.bottomNotice,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant, fontSize: 11)),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: canBuy
                    ? () {
                        if (onBuyPressed != null) {
                          onBuyPressed!();
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('자재 ID: $materialId (${DetailTexts.navigateOrderPayment})')),
                          );
                        }
                      }
                    : null,
                child: Text(buttonText, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static MaterialItem? _findItem(int id) {
    final raw = DummyMaterialStore.findMaterial(id);
    if (raw != null) return MaterialItem.fromJson(raw);
    if (DummyMaterialStore.materials.isNotEmpty) {
      return MaterialItem.fromJson(DummyMaterialStore.materials.first);
    }
    return null;
  }

  static List<PickupSlot> _findSlots(int id) {
    final rawSlots = DummyMaterialStore.slotsOf(id);
    return [for (final s in rawSlots) PickupSlot.fromJson(s)];
  }

  static SellerProfile _fallbackSeller(int id, String name) {
    return SellerProfile(
      companyId: id,
      companyName: name,
      industry: '공간 · 인테리어 전시',
      salesCount: 128,
      ratingAverage: 4.8,
      reviewCount: 24,
      sellingCount: 18,
    );
  }
}
