import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_colors.dart';
import '../../core/formatters.dart';
import '../signup/signup_widgets.dart';

/// 판매 등록 화면을 이루는 부분들

/// 흰색 둥근 카드
class SellCard extends StatelessWidget {
  const SellCard({super.key, required this.child, this.borderColor});

  final Widget child;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor ?? AppColors.border),
      ),
      child: child,
    );
  }
}

/// 칸 아래 빨간 안내 글씨 (TextFormField가 아닌 사진·카테고리·슬롯용)
class SellErrorText extends StatelessWidget {
  const SellErrorText(this.text, {super.key});

  final String? text;

  @override
  Widget build(BuildContext context) {
    if (text == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 4),
      child: Text(
        text!,
        style: TextStyle(fontSize: 12, color: Colors.red.shade400),
      ),
    );
  }
}

/// 화면 너비를 꽉 채우는 두 칸 탭 (전시 소품 / 전시 자재)
class SellTypeTabs extends StatelessWidget {
  const SellTypeTabs({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int>? onChanged; // null이면 누를 수 없음

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: onChanged == null ? null : () => onChanged!(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: i == selectedIndex
                        ? AppColors.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    labels[i],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: i == selectedIndex
                          ? Colors.white
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Vision AI 이미지 업로드 카드
/// - 사진 1장 (API의 photo가 1장만 받는다)
/// - Vision AI(카테고리·상품명 추천, 상태 등급)는 아직 연결 전이라 "준비 중"으로 보여 준다.
class PhotoUploadCard extends StatelessWidget {
  const PhotoUploadCard({
    super.key,
    required this.photoBytes,
    required this.onPick,
    this.errorText,
  });

  final Uint8List? photoBytes; // 고른 사진 (없으면 null)
  final VoidCallback? onPick; // 카메라/갤러리 고르기 (null이면 누를 수 없음)
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return SellCard(
      borderColor: errorText == null ? null : Colors.red.shade400,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              // 폭이 좁은 폰에서 배지와 겹쳐 넘치지 않게, 제목이 남는 공간만 쓰고 넘치면 … 처리
              const Expanded(
                child: Text(
                  'Vision AI 이미지 업로드',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Text(
                  'AI 분석 준비 중',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (photoBytes != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.memory(
                    photoBytes!,
                    width: 76,
                    height: 76,
                    fit: BoxFit.cover,
                    // 사진을 읽지 못하면 오류 대신 회색 상자를 보여 준다.
                    errorBuilder: (_, _, _) => Container(
                      width: 76,
                      height: 76,
                      color: AppColors.border,
                      child: const Icon(Icons.image_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              GestureDetector(
                onTap: onPick,
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.primary),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.photo_camera_outlined,
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: 2),
                      // Figma는 "3 / 10"이지만 API가 사진 1장만 받으므로 최대 1장
                      Text(
                        '${photoBytes == null ? 0 : 1} / 1',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Figma 자리: AI가 추천한 "카테고리 · 상품명" (예: 가구 · 라운지 체어)
                    Text(
                      'AI 추천 준비 중',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '지금은 카테고리와 상품명을 아래에서 직접 입력해 주세요.',
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.4,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SellErrorText(errorText),
        ],
      ),
    );
  }
}

/// D-Day 타임세일 카드
/// - 전시 소품(타임세일): 켜짐. 마감 일시, 최저 가격, 시간당 하락폭을 입력
///   (시작 가격은 위쪽 "판매가 / 시작가" 칸 값을 그대로 보여 준다)
/// - 전시 자재(정가): 꺼짐. "설정 불가"로 막힌다.
class TimeSaleCard extends StatelessWidget {
  const TimeSaleCard({
    super.key,
    required this.isTimesale,
    required this.enabled,
    required this.deadlineController,
    required this.startPriceController,
    required this.minPriceController,
    required this.dropPerHourController,
    required this.onPickDeadline,
    this.deadlineValidator,
    this.minPriceValidator,
    this.dropPerHourValidator,
  });

  final bool isTimesale; // 전시 소품 탭인지
  final bool enabled; // 등록 중이거나 자재 칸이 잠겼으면 false
  final TextEditingController deadlineController;
  final TextEditingController startPriceController;
  final TextEditingController minPriceController;
  final TextEditingController dropPerHourController;
  final VoidCallback onPickDeadline;
  final FormFieldValidator<String>? deadlineValidator;
  final FormFieldValidator<String>? minPriceValidator;
  final FormFieldValidator<String>? dropPerHourValidator;

  @override
  Widget build(BuildContext context) {
    final active = isTimesale && enabled;
    return SellCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'D-Day 타임세일',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: isTimesale
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
              ),
              const Spacer(),
              // 탭(소품/자재)으로 정해지므로 스위치는 상태만 보여 준다.
              Switch(value: isTimesale, onChanged: null),
            ],
          ),
          Text(
            isTimesale
                ? '소품은 시간에 따라 가격을 자동으로 낮출 수 있어요.'
                : '전시 자재는 고정가 상품으로 타임세일을 사용할 수 없어요.',
            style: TextStyle(
              fontSize: 11,
              color: isTimesale ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          const SignupLabel('마감 D-Day'),
          SignupTextField(
            hint: isTimesale ? '마감 일시를 골라 주세요' : '설정 불가',
            controller: isTimesale ? deadlineController : null,
            enabled: active,
            readOnly: true,
            onTap: onPickDeadline,
            validator: isTimesale ? deadlineValidator : null,
            suffixIcon: Icon(
              isTimesale ? Icons.calendar_today_outlined : Icons.lock_outline,
              size: 18,
            ),
          ),
          if (isTimesale)
            // Figma에는 없지만 API의 start_at(시작 시각)을 "등록 순간"으로 정했음을 알려 준다.
            const Padding(
              padding: EdgeInsets.only(top: 6, left: 4),
              child: Text(
                '등록하는 순간부터 가격이 내려가기 시작해요.',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
            ),
          const SizedBox(height: 12),
          if (isTimesale)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 시작 가격은 위쪽 "판매가 / 시작가" 칸과 같은 값을 보여 주기만 한다.
                Expanded(
                  child: _LabeledField(
                    label: '시작 가격',
                    controller: startPriceController,
                    suffix: '원',
                    enabled: active,
                    readOnly: true,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _LabeledField(
                    label: '최저 가격',
                    controller: minPriceController,
                    suffix: '원',
                    enabled: active,
                    validator: minPriceValidator,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _LabeledField(
                    label: '시간당 가격 하락폭',
                    controller: dropPerHourController,
                    suffix: '원/시간',
                    enabled: active,
                    validator: dropPerHourValidator,
                  ),
                ),
              ],
            )
          else
            // 전시 자재: Figma처럼 두 칸만 "—"로 막아 둔다.
            const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _LabeledField(label: '시작 가격', enabled: false)),
                SizedBox(width: 8),
                Expanded(
                  child: _LabeledField(label: '시간당 가격 하락폭', enabled: false),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.label,
    this.controller,
    this.suffix,
    this.enabled = true,
    this.readOnly = false,
    this.validator,
  });

  final String label;
  final TextEditingController? controller;
  final String? suffix;
  final bool enabled;
  final bool readOnly;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SignupLabel(label),
        SignupTextField(
          hint: controller == null ? '—' : '0',
          controller: controller,
          enabled: enabled,
          readOnly: readOnly,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          suffixText: controller == null ? null : suffix,
          validator: validator,
        ),
      ],
    );
  }
}

/// 수거 일정: 수거 장소, 수거 날짜, 1시간 단위 시간 슬롯(여러 개 선택)
class PickupSection extends StatelessWidget {
  const PickupSection({
    super.key,
    required this.locationController,
    required this.dateController,
    required this.onPickDate,
    required this.slotHours,
    required this.selectedHours,
    required this.disabledHours,
    required this.onToggleHour,
    this.locationEnabled = true,
    this.scheduleEnabled = true,
    this.locationValidator,
    this.dateValidator,
    this.slotErrorText,
  });

  final TextEditingController locationController;
  final TextEditingController dateController;
  final VoidCallback onPickDate;
  final List<int> slotHours; // 슬롯 시작 시각 (예: 9 → 09:00~10:00)
  final Set<int> selectedHours;
  final Set<int> disabledHours; // 오늘 이미 지난 시각
  final ValueChanged<int> onToggleHour;
  final bool locationEnabled; // 자재 등록 후 슬롯만 다시 등록할 때는 장소를 못 바꾼다
  final bool scheduleEnabled;
  final FormFieldValidator<String>? locationValidator;
  final FormFieldValidator<String>? dateValidator;
  final String? slotErrorText;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SignupLabel('수거 장소'),
        SignupTextField(
          hint: '예) KINTEX 제2전시장 4홀 하역장',
          controller: locationController,
          enabled: locationEnabled,
          validator: locationValidator,
        ),
        const SizedBox(height: 16),
        const SignupLabel('수거 날짜'),
        SignupTextField(
          hint: '수거 날짜를 골라 주세요',
          controller: dateController,
          enabled: scheduleEnabled,
          readOnly: true,
          onTap: onPickDate,
          validator: dateValidator,
          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
        ),
        const SizedBox(height: 16),
        const SignupLabel('수거 시간 슬롯 · 복수 선택'),
        // Figma처럼 한 줄에 3개, 모두 같은 너비
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 8.0;
            final width = (constraints.maxWidth - gap * 2) / 3;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final hour in slotHours)
                  SizedBox(
                    width: width,
                    child: _SlotChip(
                      label: Formatters.hourSlot(hour),
                      selected: selectedHours.contains(hour),
                      enabled: scheduleEnabled && !disabledHours.contains(hour),
                      onTap: () => onToggleHour(hour),
                    ),
                  ),
              ],
            );
          },
        ),
        SellErrorText(slotErrorText),
      ],
    );
  }
}

/// 수거 시간 슬롯 칩: 선택되면 연초록 배경 + 초록 테두리, 지난 시각은 흐리게
class _SlotChip extends StatelessWidget {
  const _SlotChip({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: !enabled
              ? AppColors.surface
              : selected
              ? AppColors.primaryLight
              : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected && enabled ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: !enabled
                ? AppColors.border
                : selected
                ? AppColors.primary
                : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
