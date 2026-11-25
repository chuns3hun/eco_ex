import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/auth/auth_provider.dart';
import '../../features/detail/detail_provider.dart';
import '../../features/detail/detail_service.dart';
import '../../models/common_texts.dart';
import '../../models/detail_texts.dart';
import 'detail_body.dart';

/// 상품 상세 화면 (Figma: docs/figma/detail_2.png)
class MaterialDetailScreen extends StatelessWidget {
  const MaterialDetailScreen({
    super.key,
    required this.materialId,
    this.service,
  });

  final int materialId;
  final DetailService? service;

  @override
  Widget build(BuildContext context) {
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
          final theme = Theme.of(ctx);
          if (provider.isLoading && provider.material == null) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (provider.error != null && provider.material == null) {
            return Scaffold(
              appBar: AppBar(title: const Text(DetailTexts.appBarTitle)),
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.wifi_off_outlined,
                      size: 48,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 12),
                    Text(provider.error!),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: () => provider.load(materialId),
                      child: const Text(CommonTexts.retry),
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
            seller: provider.seller,
            sellerError: provider.sellerError,
            slots: provider.slots,
            canBuy: provider.canBuy,
            isMyMaterial: provider.isMyMaterial,
          );
        },
      ),
    );
  }
}
