import 'package:flutter/material.dart';

import '../../core/app_format.dart';
import '../../models/detail_texts.dart';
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
          DetailTexts.gradeA,
          theme.colorScheme.primary,
          DetailTexts.gradeADesc,
        );
      case 'B':
        return (
          DetailTexts.gradeB,
          theme.colorScheme.secondary,
          DetailTexts.gradeBDesc,
        );
      case 'C':
        return (
          DetailTexts.gradeC,
          theme.colorScheme.error,
          DetailTexts.gradeCDesc,
        );
      default:
        return (
          DetailTexts.noGrade,
          theme.colorScheme.onSurfaceVariant,
          DetailTexts.gradeNoneDesc,
        );
    }
  }

  void _showGradeDialog(BuildContext context, String currentDesc) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(DetailTexts.gradeDialogTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(currentDesc, style: Theme.of(ctx).textTheme.bodyMedium),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            Text(
              DetailTexts.gradeDialogSummary,
              style: Theme.of(ctx).textTheme.bodySmall
                  ?.copyWith(color: Theme.of(ctx).colorScheme.onSurfaceVariant),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(DetailTexts.confirm),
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
    this.errorMessage,
    this.onTap,
  });

  final SellerProfile? profile;
  final String? errorMessage;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = profile;

    if (p == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest.withValues(
            alpha: 0.35,
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: theme.colorScheme.error, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                errorMessage ?? DetailTexts.sellerError,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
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
                  child: Icon(
                    Icons.business,
                    color: theme.colorScheme.primary,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.companyName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (p.industry != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          p.industry!,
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
                          Icon(
                            Icons.star,
                            size: 14,
                            color: theme.colorScheme.tertiary,
                          ),
                          Text(
                            p.ratingAverage != null
                                ? p.ratingAverage!.toStringAsFixed(1)
                                : DetailTexts.noRating,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            DetailTexts.reviewCount(p.reviewCount),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            DetailTexts.salesCount(p.salesCount),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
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
        DetailTexts.emptySlots,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [for (final slot in slots) _SlotChip(slot: slot, theme: theme)],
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
        isReserved ? '$timeStr ${DetailTexts.slotClosed}' : timeStr,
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
