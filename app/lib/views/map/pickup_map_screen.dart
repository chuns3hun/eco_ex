import 'package:flutter/material.dart';

import '../../models/material.dart';
import '../detail/material_detail_screen.dart';
import 'pickup_map_widgets.dart';

/// 수거 지도 화면 - 2단계 레이아웃
/// 실제 API와 Provider 연결은 4단계에서 진행한다.
class PickupMapScreen extends StatefulWidget {
  const PickupMapScreen({super.key});

  @override
  State<PickupMapScreen> createState() => _PickupMapScreenState();
}

class _PickupMapScreenState extends State<PickupMapScreen> {
  final TextEditingController _searchController = TextEditingController();

  String? _selectedCategory;
  String? _selectedLocation;

  // 레이아웃 확인용 임시 자재 데이터
  final List<MaterialItem> _items = [
    _sample(1, 'MDF 합판 패널', '목재', 'KINTEX 제1전시장 4홀', 264000),
    _sample(2, '알루미늄 트러스', '금속', 'COEX A홀', 726000),
    _sample(3, '전시용 냉장고', '가전', 'SETEC 제2전시장', 120000),
    _sample(4, 'LED 스포트라이트', '가전', 'KINTEX 제1전시장 4홀', 85000),
  ];

  static MaterialItem _sample(
    int id,
    String name,
    String category,
    String location,
    int price,
  ) {
    return MaterialItem(
      materialId: id,
      name: name,
      category: category,
      conditionGrade: 'A',
      saleType: SaleType.fixed,
      quantity: 5,
      weightKg: 10,
      originPrice: price,
      price: price,
      currentPrice: price,
      photoUrl: null,
      pickupLocation: location,
      sellerId: 1,
      sellerName: '(주)그린전시',
      timesale: null,
    );
  }

  @override
  void initState() {
    super.initState();
    _selectedLocation = _items.first.pickupLocation;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final keyword = _searchController.text.trim().toLowerCase();

    final filtered = _items.where((item) {
      final matchesSearch = item.pickupLocation.toLowerCase().contains(keyword);
      final matchesCategory =
          _selectedCategory == null || item.category == _selectedCategory;
      return matchesSearch && matchesCategory;
    }).toList();

    final locations = filtered
        .map((item) => item.pickupLocation)
        .toSet()
        .toList();

    final selected = locations.contains(_selectedLocation)
        ? _selectedLocation
        : (locations.isEmpty ? null : locations.first);

    final selectedItems = filtered
        .where((item) => item.pickupLocation == selected)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('수거 지도'),
        actions: [
          IconButton(
            tooltip: '새로고침',
            onPressed: () => setState(() {}),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {});
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: '수거 장소명 또는 전시장 검색',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: keyword.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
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
                    label: const Text('전체'),
                    selected: _selectedCategory == null,
                    onSelected: (_) {
                      setState(() => _selectedCategory = null);
                    },
                  ),
                  const SizedBox(width: 8),
                  for (final category in MaterialCategory.all) ...[
                    ChoiceChip(
                      label: Text(MaterialCategory.chipLabel(category)),
                      selected: _selectedCategory == category,
                      onSelected: (_) {
                        setState(() => _selectedCategory = category);
                      },
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text('현장 수거 가능 지점 ${locations.length}곳'),
            const SizedBox(height: 12),
            PickupMapCanvas(
              locations: locations,
              selectedLocation: selected,
              items: filtered,
              onSelect: (location) {
                setState(() => _selectedLocation = location);
              },
            ),
            const SizedBox(height: 24),
            Text(
              selected ?? '검색 조건에 맞는 수거 장소가 없어요',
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
