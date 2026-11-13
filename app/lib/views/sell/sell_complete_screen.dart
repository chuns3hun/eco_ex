import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import 'sell_widgets.dart';

/// 자재 등록 완료 화면. (판매 등록 PRD 3-i, 4장)
/// Figma: docs/figma/sell_complete.png
/// 2단계(레이아웃): 보여 줄 값을 하나씩 받는다. 3단계에서 자재 응답 모델(Material)로 바꾼다.
/// "홈으로"와 폰의 뒤로 가기는 이 화면을 닫는다. 메인 화면은 이미 홈 탭으로 바뀌어 있다.
class SellCompleteScreen extends StatelessWidget {
  const SellCompleteScreen({
    super.key,
    required this.isTimesale,
    required this.category,
    required this.name,
    required this.quantity,
    required this.weightKg,
    required this.firstPrice,
    required this.secondPrice,
    this.deadline,
    required this.pickupLocation,
    required this.pickupTimes,
  });

  final bool isTimesale;
  final String category;
  final String name;
  final int quantity;
  final double weightKg;

  /// 타임세일: 시작가 / 정가: 판매가
  final int firstPrice;

  /// 타임세일: 최저가 / 정가: 원가
  final int secondPrice;

  /// 타임세일 마감 일시 (정가는 null)
  final DateTime? deadline;
  final String pickupLocation;

  /// 수거 시간 (각 슬롯의 시작 시각, 같은 날짜)
  final List<DateTime> pickupTimes;

  // 배치 숫자 (Figma 기준)
  static const double _sidePadding = 20;
  static const double _logoBox = 28;
  static const double _checkSize = 56;

  // 화면 글자: 3단계에서 models/sell_texts.dart로 옮긴다
  static const String _headerTitle = '자재 등록 완료';
  static const String _title = '자재가 등록되었어요';
  static const String _description =
      '등록한 자재와 판매 조건을 확인해 주세요.\n새로운 거래를 시작할 준비가 되었어요.';
  static const String _summaryTitle = '등록 요약';
  static const String _gradeBadge = '등급 분석 전';
  static const String _startPrice = '시작가';
  static const String _minPrice = '최저가';
  static const String _price = '판매가';
  static const String _originPrice = '원가';
  static const String _scheduleTitle = '수거 일정';
  static const String _locationLabel = '수거 장소';
  static const String _dateLabel = '수거 날짜';
  static const String _timeLabel = '수거 가능 시간';
  static const String _nextTitle = '등록 자재를 확인해 보세요';
  static const String _nextDescription = '자재 상세 화면에서 등록 내용과 판매 조건을 확인할 수 있어요.';
  static const String _detailButton = '등록 자재 확인';
  static const String _homeButton = '홈으로';
  static const String _comingSoon = '준비 중인 기능이에요';

  /// 등록 자재 확인: 자재 상세 화면이 아직 없어 안내만 (PRD 10-10)
  void _onDetailPressed(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(_comingSoon),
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
            Text(_headerTitle, style: theme.textTheme.titleMedium),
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
              _title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(_description, textAlign: TextAlign.center, style: muted),
            const SizedBox(height: 24),
            SellBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SellCardTitle(_summaryTitle),
                  const SizedBox(height: 8),
                  Text('$category > $name', style: muted),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(name, style: theme.textTheme.titleMedium),
                      ),
                      SellBadge(_gradeBadge),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '수량 $quantity개 · 중량 ${_weightText(weightKg)}kg',
                    style: muted,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: SellPriceBox(
                          label: isTimesale ? _startPrice : _price,
                          value: firstPrice,
                          highlight: true,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SellPriceBox(
                          label: isTimesale ? _minPrice : _originPrice,
                          value: secondPrice,
                        ),
                      ),
                    ],
                  ),
                  if (deadline != null) ...[
                    const SizedBox(height: 8),
                    Text('마감 ${_dateTimeText(deadline!)}', style: muted),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            SellBox(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SellCardTitle(_scheduleTitle),
                  const SizedBox(height: 8),
                  SellInfoRow(label: _locationLabel, value: pickupLocation),
                  if (pickupTimes.isNotEmpty)
                    SellInfoRow(
                      label: _dateLabel,
                      value: _fullDateText(pickupTimes.first),
                    ),
                  const SizedBox(height: 8),
                  Text(_timeLabel, style: muted),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final time in pickupTimes)
                        SellBadge(_slotText(time)),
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
                          _nextTitle,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(_nextDescription, style: muted),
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
                label: const Text(_detailButton),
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
                child: const Text(_homeButton),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 글자 모양: 3단계에서 sell_provider.dart로 옮긴다
  static const List<String> _weekdays = ['월', '화', '수', '목', '금', '토', '일'];
  static String _two(int n) => n.toString().padLeft(2, '0');
  static String _weightText(double kg) =>
      kg == kg.roundToDouble() ? kg.toInt().toString() : kg.toString();
  static String _fullDateText(DateTime d) =>
      '${d.year}년 ${d.month}월 ${d.day}일 (${_weekdays[d.weekday - 1]})';
  static String _dateTimeText(DateTime d) =>
      '${d.year}.${_two(d.month)}.${_two(d.day)} '
      '(${_weekdays[d.weekday - 1]}) ${_two(d.hour)}:${_two(d.minute)}';
  static String _slotText(DateTime t) =>
      '${_two(t.hour)}:00~${_two(t.hour + 1)}:00';
}
