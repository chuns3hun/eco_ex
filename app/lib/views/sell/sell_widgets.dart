import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../features/sell/sell_provider.dart';

/// 판매 등록 화면·완료 화면이 같이 쓰는 작은 위젯. (판매 등록 PRD 10-29)
/// 화면 파일이 300줄을 넘지 않게 따로 모았다.

/// 위에 굵은 이름표, 아래에 입력 칸
class SellLabeled extends StatelessWidget {
  const SellLabeled({
    super.key,
    required this.label,
    required this.child,
    this.bottomGap = SellLabeled.fieldGap,
  });

  final String label;
  final Widget child;
  final double bottomGap;

  /// 칸과 칸 사이, 이름표와 칸 사이 (Figma 기준)
  static const double fieldGap = 14;
  static const double labelGap = 6;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: bottomGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: SellLabeled.labelGap),
          child,
        ],
      ),
    );
  }
}

/// 옅은 테두리 흰 상자 (Vision AI, 타임세일)
class SellBox extends StatelessWidget {
  const SellBox({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: child,
    );
  }
}

/// 눌러서 고르는 칸 (날짜·마감 일시). 입력 칸과 같은 모양.
class SellPickerField extends StatelessWidget {
  const SellPickerField({
    super.key,
    required this.text,
    required this.hint,
    required this.icon,
    required this.onTap,
    this.error,
  });

  final String? text;
  final String hint;
  final IconData icon;
  final VoidCallback? onTap;

  /// 칸 아래 빨간 안내
  final String? error;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: InputDecorator(
        isEmpty: text == null,
        decoration: InputDecoration(
          enabled: onTap != null,
          hintText: hint,
          errorText: error,
          suffixIcon: Icon(icon),
        ),
        child: text == null ? null : Text(text!),
      ),
    );
  }
}

/// 입력 칸이 아닌 곳(사진, 칩) 아래에 빨간 안내를 보여 준다
class SellFieldMessage extends StatelessWidget {
  const SellFieldMessage({super.key, required this.error});

  final String? error;

  @override
  Widget build(BuildContext context) {
    final message = error;
    if (message == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 12),
      child: Text(
        message,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.error,
        ),
      ),
    );
  }
}

/// 수거 시간 칩. 고르면 옅은 초록 바탕 + 초록 테두리, 누를 수 없으면 흐리게.
class SellSlotChip extends StatelessWidget {
  const SellSlotChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final radius = BorderRadius.circular(AppTheme.radius);
    return Opacity(
      opacity: onTap == null ? 0.4 : 1,
      child: Material(
        color: selected
            ? colors.primary.withValues(alpha: 0.12)
            : colors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? colors.primary : colors.outlineVariant,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: selected ? colors.primary : null,
                fontWeight: selected ? FontWeight.bold : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SellCardTitle extends StatelessWidget {
  const SellCardTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(context).textTheme.bodySmall
        ?.copyWith(fontWeight: FontWeight.bold),
  );
}

/// 옅은 초록 바탕 작은 글자 (등급 배지, 수거 시간)
class SellBadge extends StatelessWidget {
  const SellBadge(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: colors.primary.withValues(alpha: 0.4)),
      ),
      child: Text(
        text,
        style: theme.textTheme.bodySmall?.copyWith(
          color: colors.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

/// 가격 상자: 회색 작은 이름 + 굵은 가격 (첫 번째는 초록)
class SellPriceBox extends StatelessWidget {
  const SellPriceBox({
    super.key,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;

  /// 값이 없으면 "—"
  final int? value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            SellFormat.won(value),
            style: theme.textTheme.titleMedium?.copyWith(
              color: highlight ? colors.primary : null,
            ),
          ),
        ],
      ),
    );
  }
}

/// 한 줄: 회색 이름 + 값
class SellInfoRow extends StatelessWidget {
  const SellInfoRow({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: Text(value, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
