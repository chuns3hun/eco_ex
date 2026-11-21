import 'package:flutter/material.dart';

import '../../models/material.dart';

import '../../models/pickup_map_texts.dart';
import '../detail/material_detail_screen.dart';
import 'pickup_map_widgets.dart';
import '../../features/map/pickup_map_provider.dart';

/// 수거 지도 화면 - 2단계 레이아웃
/// 실제 API와 Provider 연결은 4단계에서 진행한다.
class PickupMapScreen extends StatefulWidget {
  const PickupMapScreen({super.key});

  @override
  State<PickupMapScreen> createState() => _PickupMapScreenState();
}

class _PickupMapScreenState extends State<PickupMapScreen> {
  final TextEditingController _searchController = TextEditingController();

  late final PickupMapProvider _provider;

  // 레이아웃 확인용 임시 자재 데이터
 

  @override
void initState() {
  super.initState();
  _provider = PickupMapProvider();
  _provider.addListener(_onProviderChanged);
  _provider.load();
}

void _onProviderChanged() {
  if (mounted) {
    setState(() {});
  }
}

  @override
void dispose() {
  _provider.removeListener(_onProviderChanged);
  _provider.dispose();
  _searchController.dispose();
  super.dispose();
}

  @override
Widget build(BuildContext context) {
  final keyword = _provider.query;

    final groups = _provider.groups;

    final filtered = [for (final group in groups) ...group.materials];

    final locations = groups.map((group) => group.location).toList();

    final selected = _provider.selectedLocation;
final selectedItems = _provider.selectedMaterials;

if (_provider.isLoading && !_provider.hasLoaded) {
  return Scaffold(
    appBar: AppBar(
      title: const Text(PickupMapTexts.screenTitle),
    ),
    body: const Center(
      child: CircularProgressIndicator(),
    ),
  );
}

if (_provider.error != null && !_provider.hasLoaded) {
  return Scaffold(
    appBar: AppBar(
      title: const Text(PickupMapTexts.screenTitle),
    ),
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_provider.error!),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _provider.load,
            child: const Text(PickupMapTexts.retry),
          ),
        ],
      ),
    ),
  );
}

    return Scaffold(
      appBar: AppBar(
        title: const Text(PickupMapTexts.screenTitle),
        actions: [
          IconButton(
  tooltip: PickupMapTexts.refresh,
  onPressed: () async {
    final error = await _provider.refresh();
    if (error == null) return;
if (!context.mounted) return;

ScaffoldMessenger.of(context).showSnackBar(
  SnackBar(content: Text(error)),
);
  },
  icon: const Icon(Icons.refresh),
),
        ],
      ),
      body: RefreshIndicator(
  onRefresh: () async {
    final error = await _provider.refresh();
    if (!mounted || error == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error)),
    );
  },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _searchController,
              onChanged: _provider.setQuery,
              decoration: InputDecoration(
                hintText: PickupMapTexts.searchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: keyword.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
  _searchController.clear();
  _provider.setQuery('');
},
                      ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text(PickupMapTexts.allCategories),
                    selected: _provider.selectedCategory == null,
onSelected: (_) {
  _provider.setCategory(null);
},
                  ),
                  const SizedBox(width: 8),
                  for (final category in MaterialCategory.all) ...[
                    ChoiceChip(
                      label: Text(MaterialCategory.chipLabel(category)),
                      selected: _provider.selectedCategory == category,
onSelected: (_) {
  _provider.setCategory(category);
},
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(PickupMapTexts.locationCount(locations.length)),
            const SizedBox(height: 12),
            PickupMapCanvas(
              locations: locations,
              selectedLocation: selected,
              items: filtered,
              onSelect: _provider.selectLocation,
            ),
            const SizedBox(height: 24),
            Text(
              selected ?? PickupMapTexts.emptyLocations,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            for (final item in selectedItems)
              PickupMapMaterialCard(
                item: item,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          MaterialDetailScreen(materialId: item.materialId),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
