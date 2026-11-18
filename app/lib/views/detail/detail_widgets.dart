import 'package:flutter/material.dart';

import '../../core/app_format.dart';
import '../../models/material.dart';
import '../../models/seller_profile.dart';

export 'price_chart.dart';

/// 1. Vision AI 상태 등급 배지 (A·B·C·분석 전)
class ConditionGradeBadge extends StatelessWidget {
  const ConditionGradeBadge({
    super.key,
    required this.grade,
    this.showHelpButton = true,
  });

  final String? grade;
  final bool showHelpButton;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (label, color, desc) = _gradeInfo(theme);

    return InkWell(
      onTap: () => _showGradeDialog(context, desc),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (showHelpButton) ...[
              const SizedBox(width: 4),
              Icon(Icons.help_outline, size: 14, color: color),
            ],
          ],
        ),
      ),
    );
  }

  (String label, Color color, String desc) _gradeInfo(ThemeData theme) {
    switch (grade) {
      case 'A':
        return (
          'A급 · 신품급',
          theme.colorScheme.primary,
          '신품급·미사용 자재입니다.\n파손, 휨, 흠집, 변색이 거의 없는 최상급 자재/소품입니다.',
        );
      case 'B':
        return (
          'B급 · 양호',
          theme.colorScheme.secondary,
          '경미한 사용감·스크래치가 있으나,\n구조적 결함이 없는 양호한 자재입니다.',
        );
      case 'C':
        return (
          'C급 · 사용감',
          theme.colorScheme.error,
          '외관 손상·오염이 있으나,\n보수 또는 부품용으로 재사용 가능한 자재입니다.',
        );
      default:
        return (
          '등급 분석 전',
          theme.colorScheme.onSurfaceVariant,
          'Vision AI가 사진을 바탕으로\n상태 등급을 판정하기 전입니다.',
        );
    }
  }

  void _showGradeDialog(BuildContext context, String currentDesc) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Vision AI 상태 등급 안내'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(currentDesc, style: Theme.of(ctx).textTheme.bodyMedium),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            Text(
              'A급: 신품급 · 미사용\nB급: 경미한 스크래치 · 구조 양호\nC급: 외관 손상 · 부품 재사용용',
              style: Theme.of(ctx).textTheme.bodySmall?.copyWith(color: Colors.grey[700]),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }
}

/// 2. 판매자 프로필 카드
class SellerProfileCard extends StatelessWidget {
  const SellerProfileCard({
    super.key,
    required this.profile,
    this.onTap,
  });

  final SellerProfile? profile;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = profile;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.business, color: theme.colorScheme.primary, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p?.companyName ?? '판매자 정보 로딩 중',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (p?.industry != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          p!.industry!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 4,
                        runSpacing: 2,
                        children: [
                          Icon(Icons.star, size: 14, color: Colors.amber[700]),
                          Text(
                            p?.ratingAverage != null
                                ? p!.ratingAverage!.toStringAsFixed(1)
                                : '평가 없음',
                            style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '· 후기 ${p?.reviewCount ?? 0}개',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '· 판매 ${p?.salesCount ?? 0}건',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: theme.colorScheme.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 3. 수거 슬롯 안내 칩 목록
class PickupSlotChips extends StatelessWidget {
  const PickupSlotChips({super.key, required this.slots});

  final List<PickupSlot> slots;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (slots.isEmpty) {
      return Text(
        '등록된 수거 가능 시간이 없습니다.',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final slot in slots)
          _SlotChip(slot: slot, theme: theme),
      ],
    );
  }
}

class _SlotChip extends StatelessWidget {
  const _SlotChip({required this.slot, required this.theme});

  final PickupSlot slot;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final isReserved = slot.isReserved;
    final timeStr = AppFormat.dateTime(slot.pickupTime);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isReserved
            ? theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5)
            : theme.colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isReserved
              ? theme.colorScheme.outlineVariant
              : theme.colorScheme.primary.withValues(alpha: 0.4),
        ),
      ),
      child: Text(
        isReserved ? '$timeStr (마감)' : timeStr,
        style: theme.textTheme.bodySmall?.copyWith(
          color: isReserved
              ? theme.colorScheme.onSurfaceVariant
              : theme.colorScheme.primary,
          decoration: isReserved ? TextDecoration.lineThrough : null,
          fontWeight: isReserved ? FontWeight.normal : FontWeight.w600,
        ),
      ),
    );
  }
}
