import 'package:flutter/material.dart';

import '../../core/app_format.dart';
import '../../core/app_theme.dart';
import '../../models/material.dart';
import '../../models/order_texts.dart';

/// 수거 시간 슬롯 2열 그리드 선택기 (Figma: docs/figma/order_payment.png)
/// - 예약 가능한 슬롯: 흰 바탕 + 테두리
/// - 선택된 슬롯: 초록 바탕 + 흰 글자
/// - 예약 마감 / 지난 시간 슬롯: 회색 + 취소선 + "마감"
class OrderSlotSelector extends StatelessWidget {
  const OrderSlotSelector({
    super.key,
    required this.slots,
    required this.selectedSlotId,
    required this.onSelect,
    this.now,
  });

  final List<PickupSlot> slots;
  final int? selectedSlotId;
  final ValueChanged<int> onSelect;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (slots.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Center(
          child: Text(
            OrderTexts.emptySlots,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    final currentTime = now ?? DateTime.now();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          OrderTexts.slotTitle,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 2.8,
          ),
          itemCount: slots.length,
          itemBuilder: (context, index) {
            final slot = slots[index];
            final isPast = slot.pickupTime.isBefore(currentTime);
            final isClosed = slot.isReserved || isPast;
            final isSelected = slot.pickupId == selectedSlotId;

            Color bgColor;
            Color textColor;
            BorderSide border;

            if (isClosed) {
              bgColor = colors.surfaceContainerHighest.withAlpha(120);
              textColor = colors.onSurfaceVariant.withAlpha(120);
              border = BorderSide(color: colors.outlineVariant.withAlpha(80));
            } else if (isSelected) {
              bgColor = colors.primary;
              textColor = colors.onPrimary;
              border = BorderSide(color: colors.primary);
            } else {
              bgColor = theme.scaffoldBackgroundColor;
              textColor = colors.onSurface;
              border = BorderSide(color: colors.outlineVariant);
            }

            return InkWell(
              key: Key('order_slot_${slot.pickupId}'),
              onTap: isClosed ? null : () => onSelect(slot.pickupId),
              borderRadius: BorderRadius.circular(AppTheme.radius),
              child: Container(
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                  border: Border.fromBorderSide(border),
                ),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        AppFormat.dateTime(slot.pickupTime),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: textColor,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          decoration: isClosed
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isClosed) ...[
                      const SizedBox(width: 4),
                      Text(
                        OrderTexts.slotClosed,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: textColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
