import 'package:flutter/material.dart';

import '../../core/app_format.dart';
import '../../models/material.dart';
import '../../models/pickup_map_texts.dart';

/// 주소 문자열 기반 가상 지도.
/// 실제 지리적 위치가 아닌 시각적 배치이다.
class PickupMapCanvas extends StatelessWidget {
  const PickupMapCanvas({
    super.key,
    required this.locations,
    required this.selectedLocation,
    required this.items,
    required this.onSelect,
  });

  final List<String> locations;
  final String? selectedLocation;
  final List<MaterialItem> items;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      height: 280,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final positions = <Alignment>[
            const Alignment(-0.72, -0.55),
            const Alignment(0.65, -0.12),
            const Alignment(-0.12, 0.65),
            const Alignment(0.68, 0.68),
            const Alignment(-0.65, 0.35),
            Alignment.center,
          ];

          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _MapBackgroundPainter(
                    roadColor: colors.outlineVariant,
                    parkColor: colors.primaryContainer,
                  ),
                ),
              ),
              if (locations.isEmpty)
                const Center(child: Text('검색 조건에 맞는 수거 장소가 없어요')),
              for (var i = 0; i < locations.length; i++)
                Align(
                  alignment: positions[i % positions.length],
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: PickupLocationPin(
                      location: locations[i],
                      count: items
                          .where((item) => item.pickupLocation == locations[i])
                          .length,
                      selected: selectedLocation == locations[i],
                      onTap: () => onSelect(locations[i]),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// 선택 상태와 자재 건수를 표시하는 거점 핀.
class PickupLocationPin extends StatelessWidget {
  const PickupLocationPin({
    super.key,
    required this.location,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String location;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: selected ? colors.primary : colors.surface,
      elevation: selected ? 5 : 2,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: Key('pickup_pin_$location'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.location_on,
                size: selected ? 22 : 19,
                color: selected ? colors.onPrimary : colors.primary,
              ),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  location,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: selected ? colors.onPrimary : colors.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: selected ? colors.onPrimary : colors.primaryContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  PickupMapTexts.materialCount(count),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: selected
                        ? colors.primary
                        : colors.onPrimaryContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 판매 중인 자재 요약 카드.
class PickupMapMaterialCard extends StatelessWidget {
  const PickupMapMaterialCard({
    super.key,
    required this.item,
    required this.onTap,
  });

  final MaterialItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final price = item.saleType == SaleType.timesale
        ? item.currentPrice
        : item.price;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        key: Key('pickup_material_${item.materialId}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 78,
                height: 78,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: item.photoUrl == null || item.photoUrl!.isEmpty
                    ? Icon(Icons.image_outlined, color: colors.onSurfaceVariant)
                    : Image.network(
                        item.photoUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.image_outlined),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 5,
                      runSpacing: 4,
                      children: [
                        _InfoTag(MaterialCategory.chipLabel(item.category)),
                        _InfoTag(
                          item.saleType == SaleType.fixed
                              ? PickupMapTexts.fixedPrice
                              : PickupMapTexts.timesale,
                        ),
                        _InfoTag(
  item.conditionGrade ?? PickupMapTexts.gradePending,
),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      item.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      price == null
                          ? PickupMapTexts.priceUnavailable
                          : AppFormat.won(price),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      PickupMapTexts.materialQuantity(
                        item.quantity,
                        item.weightKg,
                      ),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoTag extends StatelessWidget {
  const _InfoTag(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, color: colors.onSecondaryContainer),
      ),
    );
  }
}

/// 실제 좌표 없이 지도 느낌을 표현하는 배경.
class _MapBackgroundPainter extends CustomPainter {
  const _MapBackgroundPainter({
    required this.roadColor,
    required this.parkColor,
  });

  final Color roadColor;
  final Color parkColor;

  @override
  void paint(Canvas canvas, Size size) {
    final park = Paint()..color = parkColor;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.08,
          size.height * 0.12,
          size.width * 0.30,
          size.height * 0.30,
        ),
        const Radius.circular(22),
      ),
      park,
    );

    final road = Paint()
      ..color = roadColor
      ..strokeWidth = 13
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(0, size.height * 0.45)
      ..lineTo(size.width, size.height * 0.45)
      ..moveTo(size.width * 0.45, 0)
      ..lineTo(size.width * 0.65, size.height);

    canvas.drawPath(path, road);
  }

  @override
  bool shouldRepaint(covariant _MapBackgroundPainter old) {
    return old.roadColor != roadColor || old.parkColor != parkColor;
  }
}
