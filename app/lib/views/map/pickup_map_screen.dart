import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../common/simple_page.dart';
import '../../features/map/pickup_map_provider.dart';
import '../../features/map/pickup_map_service.dart';
import '../../models/common_texts.dart';
import '../../models/material.dart';
import '../../models/pickup_map_texts.dart';
import '../detail/material_detail_screen.dart';
import '../home/home_widgets.dart';
import 'pickup_map_widgets.dart';

/// 수거 지도 화면. 판매 중인 자재를 수거 장소별 핀으로 보여 주고,
/// 핀을 누르면 그 장소의 자재 카드가 아래에 나온다.
class PickupMapScreen extends StatelessWidget {
  const PickupMapScreen({super.key, this.service});

  /// 테스트에서 넣는 서비스 (없으면 기본 서비스)
  final PickupMapService? service;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => PickupMapProvider(service: service)..load(),
      child: const _PickupMapView(),
    );
  }
}

class _PickupMapView extends StatefulWidget {
  const _PickupMapView();

  @override
  State<_PickupMapView> createState() => _PickupMapViewState();
}

class _PickupMapViewState extends State<_PickupMapView> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// 새로고침. 실패하면 목록은 그대로 두고 안내만 띄운다.
  Future<void> _refresh(BuildContext context) async {
    final error = await context.read<PickupMapProvider>().refresh();
    if (error == null || !context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }

  void _openDetail(BuildContext context, MaterialItem item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MaterialDetailScreen(materialId: item.materialId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PickupMapProvider>();

    if (provider.isLoading && !provider.hasLoaded) {
      return SimplePage(
        title: PickupMapTexts.screenTitle,
        child: const CircularProgressIndicator(),
      );
    }

    if (provider.error != null && !provider.hasLoaded) {
      return SimplePage(
        title: PickupMapTexts.screenTitle,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(provider.error!),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: provider.load,
              child: const Text(CommonTexts.retry),
            ),
          ],
        ),
      );
    }

    if (provider.items.isEmpty) {
      return SimplePage(
        title: PickupMapTexts.screenTitle,
        child: const Text(PickupMapTexts.emptyMaterials),
      );
    }

    final groups = provider.groups;
    final selected = provider.selectedLocation;
    final selectedItems = provider.selectedMaterials;
    final now = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: const Text(PickupMapTexts.screenTitle),
        actions: [
          IconButton(
            tooltip: PickupMapTexts.refresh,
            onPressed: () => _refresh(context),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _refresh(context),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            // 1) 수거 장소 이름 검색
            TextField(
              controller: _searchController,
              onChanged: provider.setQuery,
              decoration: InputDecoration(
                hintText: PickupMapTexts.searchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: provider.query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: PickupMapTexts.clearSearch,
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchController.clear();
                          provider.setQuery('');
                        },
                      ),
              ),
            ),
            const SizedBox(height: 12),

            // 2) 카테고리 칩 6개 (전체 + 5개)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text(PickupMapTexts.allCategories),
                    selected: provider.selectedCategory == null,
                    onSelected: (_) => provider.setCategory(null),
                  ),
                  for (final category in MaterialCategory.all) ...[
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(MaterialCategory.chipLabel(category)),
                      selected: provider.selectedCategory == category,
                      onSelected: (_) => provider.setCategory(category),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 3) 지도와 핀
            Text(PickupMapTexts.locationCount(groups.length)),
            const SizedBox(height: 12),
            PickupMapCanvas(
              groups: groups,
              selectedLocation: selected,
              onSelect: provider.selectLocation,
            ),

            // 4) 고른 장소의 자재 카드 (홈과 같은 카드, 2열)
            if (selected != null) ...[
              const SizedBox(height: 24),
              Text(selected, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 16,
                  childAspectRatio: 0.65,
                ),
                itemCount: selectedItems.length,
                itemBuilder: (context, index) {
                  final item = selectedItems[index];
                  return HomeMaterialCard(
                    item: item,
                    now: now,
                    onTap: () => _openDetail(context, item),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
