import 'package:flutter/material.dart';

import '../../models/pickup_location_group.dart';
import '../../models/pickup_map_texts.dart';

/// 수거 장소 핀을 놓는 가상 지도. 실제 좌표(위도·경도)가 없으므로
/// 정해 둔 자리 6곳에 장소를 차례로 놓는다.
/// 장소가 7곳 이상이면 핀이 겹친다. (지금 더미 장소는 3곳)
class PickupMapCanvas extends StatelessWidget {
  const PickupMapCanvas({
    super.key,
    required this.groups,
    required this.selectedLocation,
    required this.onSelect,
  });

  final List<PickupLocationGroup> groups;
  final String? selectedLocation;
  final ValueChanged<String> onSelect;

  /// 핀을 놓는 자리 (지도 가운데가 0, 0)
  static const List<Alignment> _positions = [
    Alignment(-0.72, -0.55),
    Alignment(0.65, -0.12),
    Alignment(-0.12, 0.65),
    Alignment(0.68, 0.68),
    Alignment(-0.65, 0.35),
    Alignment.center,
  ];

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
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _MapBackgroundPainter(
                roadColor: colors.outlineVariant,
                parkColor: colors.primaryContainer,
              ),
            ),
          ),
          if (groups.isEmpty)
            const Center(child: Text(PickupMapTexts.emptyLocations)),
          for (var i = 0; i < groups.length; i++)
            Align(
              alignment: _positions[i % _positions.length],
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: PickupLocationPin(
                  location: groups[i].location,
                  count: groups[i].materialCount,
                  selected: selectedLocation == groups[i].location,
                  onTap: () => onSelect(groups[i].location),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 장소명과 자재 수를 보여 주는 핀. 고른 핀은 초록으로 칠한다.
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
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Material(
      color: selected ? colors.primary : theme.scaffoldBackgroundColor,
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

/// 실제 좌표 없이 지도 느낌을 내는 배경 (공원 하나, 길 두 줄)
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
