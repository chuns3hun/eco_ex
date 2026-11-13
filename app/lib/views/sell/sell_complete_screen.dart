import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../features/sell/sell_provider.dart';
import '../../models/material.dart';
import '../../models/sell_texts.dart';
import 'sell_widgets.dart';

/// 자재 등록 완료 화면. (판매 등록 PRD 3-i, 4장)
/// Figma: docs/figma/sell_complete.png
/// 입력값이 아니라 서버(더미) 응답으로 보여 준다. 글자는 SellTexts, 모양은 SellFormat.
/// "홈으로"와 폰의 뒤로 가기는 이 화면을 닫는다. 메인 화면은 이미 홈 탭으로 바뀌어 있다.
class SellCompleteScreen extends StatelessWidget {
  const SellCompleteScreen({
    super.key,
    required this.material,
    required this.slots,
  });

  /// 서버(더미) 응답의 자재 (PRD 10-25)
  final MaterialItem material;

  /// 서버(더미) 응답의 수거 슬롯 (시간순, 같은 날짜)
  final List<PickupSlot> slots;

  // 배치 숫자 (Figma 기준)
  static const double _sidePadding = 20;
  static const double _logoBox = 28;
  static const double _checkSize = 56;

  /// 등록 자재 확인: 자재 상세 화면이 아직 없어 안내만 (PRD 10-10)
  void _onDetailPressed(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(SellTexts.comingSoon),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final timesale = material.timesale;

    return Scaffold(
      // 바탕은 옅은 회색, 카드는 흰색 (회원가입 완료 화면과 같음)
      backgroundColor: colors.surfaceContainerLow,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: colors.surfaceContainerLowest,
        titleSpacing: _sidePadding,
        title: Row(
          children: [
            Container(
              width: _logoBox,
              height: _logoBox,
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: BorderRadius.circular(AppTheme.radius / 2),
              ),
              child: Icon(Icons.eco, color: colors.onPrimary, size: 18),
            ),
            const SizedBox(width: 8),
            Text(SellTexts.completeTitle, style: theme.textTheme.titleMedium),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(_sidePadding, 24, _sidePadding, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(Icons.check_circle, color: colors.primary, size: _checkSize),
            const SizedBox(height: 12),
            Text(
              SellTexts.completeHeadline,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              SellTexts.completeDescription,
              textAlign: TextAlign.center,
              style: muted,
            ),
            const SizedBox(height: 24),
            SellBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SellCardTitle(SellTexts.summaryTitle),
                  const SizedBox(height: 8),
                  Text(
                    SellTexts.categoryPath(material.category, material.name),
                    style: muted,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          material.name,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      SellBadge(SellTexts.gradeBadge(material.conditionGrade)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    SellTexts.amountLine(
                      material.quantity,
                      SellFormat.weight(material.weightKg),
                    ),
                    style: muted,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: SellPriceBox(
                          label: timesale != null
                              ? SellTexts.startPrice
                              : SellTexts.price,
                          value: timesale?.startPrice ?? material.price,
                          highlight: true,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SellPriceBox(
                          label: timesale != null
                              ? SellTexts.minPrice
                              : SellTexts.originPrice,
                          value: timesale?.minPrice ?? material.originPrice,
                        ),
                      ),
                    ],
                  ),
                  if (timesale != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      SellTexts.deadlineLine(
                        SellFormat.dateTime(timesale.deadline),
                      ),
                      style: muted,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            SellBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SellCardTitle(SellTexts.scheduleTitle),
                  const SizedBox(height: 8),
                  SellInfoRow(
                    label: SellTexts.scheduleLocation,
                    value: material.pickupLocation,
                  ),
                  if (slots.isNotEmpty)
                    SellInfoRow(
                      label: SellTexts.scheduleDate,
                      value: SellFormat.fullDate(slots.first.pickupTime),
                    ),
                  const SizedBox(height: 8),
                  Text(SellTexts.scheduleTimes, style: muted),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final slot in slots)
                        SellBadge(SellFormat.slot(slot.pickupTime.hour)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SellBox(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    color: colors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          SellTexts.nextTitle,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(SellTexts.nextDescription, style: muted),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(_sidePadding, 8, _sidePadding, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                key: const Key('sell_complete_detail'),
                onPressed: () => _onDetailPressed(context),
                icon: const Icon(Icons.arrow_forward),
                iconAlignment: IconAlignment.end,
                label: const Text(SellTexts.detailButton),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                key: const Key('sell_complete_home'),
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppTheme.buttonHeight),
                  foregroundColor: colors.primary,
                  side: BorderSide(color: colors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                  ),
                ),
                child: const Text(SellTexts.homeButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
