import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/auth/auth_provider.dart';
import '../../features/detail/detail_provider.dart';
import '../../features/detail/detail_service.dart';
import '../../models/detail_texts.dart';
import '../../models/material.dart';
import '../../models/seller_profile.dart';
import 'detail_body.dart';

/// 상품 상세 화면 (Figma: docs/figma/detail_2.png)
class MaterialDetailScreen extends StatelessWidget {
  const MaterialDetailScreen({
    super.key,
    required this.materialId,
    this.service,
    this.dummyItem,
    this.dummySeller,
    this.dummySlots,
    this.onBuyPressed,
  });

  final int materialId;
  final DetailService? service;
  final MaterialItem? dummyItem;
  final SellerProfile? dummySeller;
  final List<PickupSlot>? dummySlots;
  final VoidCallback? onBuyPressed;

  @override
  Widget build(BuildContext context) {
    if (dummyItem != null) {
      return DetailBody(
        materialId: materialId,
        item: dummyItem!,
        seller: dummySeller ?? _fallbackSeller(dummyItem!.sellerId, dummyItem!.sellerName),
        slots: dummySlots ?? const [],
        canBuy: dummyItem!.quantity > 0 && !(dummyItem!.timesale?.isEnded ?? false),
        isMyMaterial: false,
        onBuyPressed: onBuyPressed,
      );
    }

    return ChangeNotifierProvider(
      create: (ctx) {
        AuthProvider? auth;
        try {
          auth = ctx.read<AuthProvider>();
        } catch (_) {}
        return DetailProvider(service: service ?? DetailService(), auth: auth)
          ..load(materialId);
      },
      child: Consumer<DetailProvider>(
        builder: (ctx, provider, _) {
          if (provider.isLoading && provider.material == null) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          if (provider.error != null && provider.material == null) {
            return Scaffold(
              appBar: AppBar(title: const Text(DetailTexts.appBarTitle)),
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.wifi_off_outlined, size: 48, color: Colors.grey),
                    const SizedBox(height: 12),
                    Text(provider.error!),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: () => provider.load(materialId),
                      child: const Text(DetailTexts.retryButton),
                    ),
                  ],
                ),
              ),
            );
          }

          final item = provider.material;
          if (item == null) {
            return Scaffold(
              appBar: AppBar(title: const Text(DetailTexts.appBarTitle)),
              body: const Center(child: Text(DetailTexts.notFound)),
            );
          }

          return DetailBody(
            materialId: materialId,
            item: item,
            seller: provider.seller ?? _fallbackSeller(item.sellerId, item.sellerName),
            slots: provider.slots,
            canBuy: provider.canBuy,
            isMyMaterial: provider.isMyMaterial,
            onBuyPressed: onBuyPressed,
          );
        },
      ),
    );
  }

  static SellerProfile _fallbackSeller(int id, String name) => SellerProfile(
        companyId: id,
        companyName: name,
        industry: '공간 · 인테리어 전시',
        salesCount: 128,
        ratingAverage: 4.8,
        reviewCount: 24,
        sellingCount: 18,
      );
}
