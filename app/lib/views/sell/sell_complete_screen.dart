import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/formatters.dart';
import '../../models/material_item.dart';
import '../../models/pickup_slot.dart';
import '../../models/sale_type.dart';

/// 자재 등록 완료 화면 (Figma: sell_complete.png)
/// - 등록 요약: 카테고리·판매 방식, 상품명, 등급 배지, 가격 두 칸
/// - 수거 일정: 수거일, 수거 장소, 수거 가능 시간
class SellCompleteScreen extends StatelessWidget {
  const SellCompleteScreen({
    super.key,
    required this.material,
    required this.slots,
  });

  final MaterialItem material;
  final List<PickupSlot> slots;

  @override
  Widget build(BuildContext context) {
    final isTimesale = material.saleType == SaleType.timesale;
    final timesale = material.timesale;

    // 가격 두 칸: 타임세일은 시작가·최저판매가, 정가는 판매가·원가
    final (
      String leftLabel,
      int? leftValue,
      String rightLabel,
      int? rightValue,
    ) = isTimesale
        ? ('시작가', timesale?.startPrice, '최저판매가', timesale?.minPrice)
        : ('판매가', material.price, '원가', material.originPrice);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        automaticallyImplyLeading: false, // 등록은 이미 끝났으므로 뒤로 가기 없음
        titleSpacing: 20,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(
                Icons.eco_outlined,
                color: Colors.white,
                size: 16,
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              '자재 등록 완료',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
      body: SafeArea(
        minimum: const EdgeInsets.only(bottom: 16),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                // 체크 아이콘이 머리말(AppBar)에 붙어 잘려 보이지 않게 위쪽 여백을 넉넉히 둔다.
                padding: const EdgeInsets.fromLTRB(20, 48, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      key: const ValueKey('sell-complete-check'),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          color: AppColors.primaryLight,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_circle,
                          color: AppColors.primary,
                          size: 44,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      '자재가 등록되었어요',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '등록한 자재와 판매 조건을 확인해 주세요.\n새로운 거래를 시작할 준비가 되었어요.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    _Card(
                      title: '등록 요약',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '${material.category?.label ?? '-'} · ${material.saleType.tabLabel}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  material.name,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _GradeBadge(grade: material.conditionGrade),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _PriceBox(
                                  label: leftLabel,
                                  value: leftValue,
                                  highlight: true,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _PriceBox(
                                  label: rightLabel,
                                  value: rightValue,
                                ),
                              ),
                            ],
                          ),
                          if (isTimesale && timesale != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              '마감 ${Formatters.dateTime(timesale.deadline)} · '
                              '1시간마다 ${Formatters.won(timesale.dropPerHour)}씩 내려가요',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _Card(
                      title: '수거 일정',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _InfoRow(
                            label: '수거일',
                            value: slots.isEmpty
                                ? '-'
                                : Formatters.koreanDate(slots.first.pickupTime),
                          ),
                          const SizedBox(height: 6),
                          _InfoRow(
                            label: '수거 장소',
                            value: material.pickupLocation,
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            '수거 가능 시간',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          // Figma처럼 한 줄에 2개
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final width = (constraints.maxWidth - 8) / 2;
                              return Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final slot in slots)
                                    Container(
                                      width: width,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryLight,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      child: Text(
                                        Formatters.hourSlot(
                                          slot.pickupTime.hour,
                                        ),
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    const _Card(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.inventory_2_outlined,
                            color: AppColors.primary,
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '등록 자재를 확인해 보세요',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  '자재 상세 화면에서 등록 내용과 판매 조건을 확인할 수 있어요.',
                                  style: TextStyle(fontSize: 12, height: 1.4),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton.icon(
                      // 자재 상세 화면은 아직 없어서 안내만 한다.
                      onPressed: () => ScaffoldMessenger.of(context)
                          .showSnackBar(
                            const SnackBar(content: Text('자재 상세 화면은 준비 중이에요.')),
                          ),
                      iconAlignment: IconAlignment.end,
                      icon: const Icon(Icons.arrow_forward, size: 18),
                      label: const Text('등록 자재 확인'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        textStyle: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton(
                      // 맨 처음 화면(임시 홈)으로 돌아간다.
                      onPressed: () =>
                          Navigator.of(context)
                              .popUntil((route) => route.isFirst),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('홈으로'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 등급 배지: DB 기준 A·B·C. Vision AI 연결 전에는 "등급 분석 전"
class _GradeBadge extends StatelessWidget {
  const _GradeBadge({required this.grade});

  final String? grade;

  @override
  Widget build(BuildContext context) {
    final analyzed = grade != null;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: analyzed ? AppColors.primaryLight : AppColors.surface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        analyzed ? '$grade급' : '등급 분석 전',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: analyzed ? AppColors.primary : AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _PriceBox extends StatelessWidget {
  const _PriceBox({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final int? value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value == null ? '—' : Formatters.won(value!),
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: highlight ? AppColors.primary : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 64,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.title});

  final Widget child;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Text(
              title!,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
          ],
          child,
        ],
      ),
    );
  }
}
