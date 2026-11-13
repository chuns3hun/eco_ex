import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_theme.dart';
import '../../features/sell/sell_provider.dart';
import '../../models/material.dart';
import '../../models/sell_texts.dart';
import 'sell_widgets.dart';

/// 판매 상품 등록 화면. (판매 등록 PRD 3장, 4장)
/// Figma: docs/figma/sell_timesale.png, sell_fixed.png
/// 화면 글자는 SellTexts, 숫자·날짜 모양은 SellFormat에서 꺼내 쓴다.
/// 사진 고르기·칸 검사·등록은 4단계에서 연결한다.
class SellScreen extends StatefulWidget {
  const SellScreen({super.key});

  @override
  State<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends State<SellScreen> {
  // 배치 숫자 (Figma 기준)
  static const double _sidePadding = 16;
  static const double _fieldGap = SellLabeled.fieldGap;
  static const double _photoBox = 88;
  static const double _slotGap = 8;
  SaleType _tab = SaleType.timesale; // 처음에는 전시 소품 (PRD 10-3)
  String? _category;
  DateTime? _deadline;
  DateTime? _pickupDate;
  final Set<int> _slots = {};

  final _nameController = TextEditingController();
  final _quantityController = TextEditingController();
  final _weightController = TextEditingController();
  final _priceController = TextEditingController();
  final _originPriceController = TextEditingController();
  final _startPriceController = TextEditingController();
  final _minPriceController = TextEditingController();
  final _dropController = TextEditingController();
  final _locationController = TextEditingController();

  bool get _isTimesale => _tab == SaleType.timesale;

  @override
  void dispose() {
    for (final c in [
      _nameController,
      _quantityController,
      _weightController,
      _priceController,
      _originPriceController,
      _startPriceController,
      _minPriceController,
      _dropController,
      _locationController,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _onSubmitPressed() {
    // 4단계: SellProvider로 칸 검사·등록
  }

  void _onPhotoPressed() {
    // 4단계: 카메라 / 갤러리에서 사진 고르기
  }

  /// 오늘 0시
  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// 날짜는 오늘부터 1년 뒤까지 (PRD 10-21)
  Future<DateTime?> _pickDate(DateTime? initial) => showDatePicker(
    context: context,
    initialDate: initial ?? _today,
    firstDate: _today,
    lastDate: _today.add(const Duration(days: 365)),
  );

  Future<void> _onDeadlinePressed() async {
    final date = await _pickDate(_deadline);
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: _deadline == null
          ? const TimeOfDay(hour: 18, minute: 0)
          : TimeOfDay.fromDateTime(_deadline!),
    );
    if (time == null) return;
    setState(() {
      _deadline = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _onPickupDatePressed() async {
    final date = await _pickDate(_pickupDate);
    if (date == null) return;
    setState(() {
      _pickupDate = date;
      // 오늘로 바꿔 지난 시간이 섞이면 그 칩은 풀린다 (PRD 3-e)
      _slots.removeWhere(_isPastSlot);
    });
  }

  /// 수거 날짜가 오늘이면 이미 시작한 시간은 고를 수 없다 (PRD 3-e)
  bool _isPastSlot(int hour) {
    final date = _pickupDate;
    if (date == null) return false;
    return !DateTime(
      date.year,
      date.month,
      date.day,
      hour,
    ).isAfter(DateTime.now());
  }

  void _toggleSlot(int hour) {
    setState(() {
      if (!_slots.remove(hour)) _slots.add(hour);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        leading: Padding(
          padding: const EdgeInsets.only(left: _sidePadding - 4),
          child: Center(
            child: IconButton(
              key: const Key('sell_back'),
              style: IconButton.styleFrom(
                backgroundColor: colors.surfaceContainerHighest,
              ),
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
        ),
        leadingWidth: 64,
        titleSpacing: 4,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(SellTexts.title, style: theme.textTheme.titleLarge),
            Text(
              SellTexts.subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: _sidePadding),
            child: Text(
              SellTexts.logo,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(_sidePadding, 4, _sidePadding, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<SaleType>(
                key: const Key('sell_tab'),
                showSelectedIcon: false,
                segments: [
                  for (final tab in SaleType.values)
                    ButtonSegment(
                      value: tab,
                      label: Text(SellTexts.tabLabel(tab)),
                    ),
                ],
                selected: {_tab},
                onSelectionChanged: (selected) =>
                    setState(() => _tab = selected.first),
              ),
              const SizedBox(height: _fieldGap),
              _visionCard(theme),
              const SizedBox(height: _fieldGap),
              SellLabeled(
                label: SellTexts.nameLabel,
                child: TextField(
                  key: const Key('sell_name'),
                  controller: _nameController,
                  maxLength: SellTexts.nameMaxLength,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    hintText: SellTexts.nameHint,
                    counterText: '',
                  ),
                ),
              ),
              SellLabeled(
                label: SellTexts.categoryLabel,
                child: _categoryChips(),
              ),
              _pair(
                SellLabeled(
                  label: SellTexts.quantityLabel,
                  child: _numberField(
                    'sell_quantity',
                    _quantityController,
                    unit: SellTexts.unitCount,
                  ),
                ),
                SellLabeled(
                  label: SellTexts.weightLabel,
                  child: TextField(
                    key: const Key('sell_weight'),
                    controller: _weightController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    // 숫자와 점 하나, 소수 둘째 자리까지 (PRD 10-22)
                    inputFormatters: [weightInputFormatter],
                    decoration: const InputDecoration(
                      suffixText: SellTexts.unitKg,
                    ),
                  ),
                ),
              ),
              // 정가 탭만 판매가 칸이 있다. 타임세일 탭은 원가만 (PRD 10-6)
              _pair(
                _isTimesale
                    ? _originPriceField()
                    : SellLabeled(
                        label: SellTexts.priceLabel,
                        child: _numberField('sell_price', _priceController),
                      ),
                _isTimesale ? null : _originPriceField(),
              ),
              _timesaleBox(theme),
              const SizedBox(height: _fieldGap),
              SellLabeled(
                label: SellTexts.locationLabel,
                child: TextField(
                  key: const Key('sell_location'),
                  controller: _locationController,
                  maxLength: SellTexts.locationMaxLength,
                  decoration: const InputDecoration(
                    hintText: SellTexts.locationHint,
                    counterText: '',
                  ),
                ),
              ),
              SellLabeled(
                label: SellTexts.pickupDateLabel,
                child: SellPickerField(
                  key: const Key('sell_pickup_date'),
                  text: _pickupDate == null
                      ? null
                      : SellFormat.date(_pickupDate!),
                  hint: SellTexts.pickupDateHint,
                  icon: Icons.expand_more,
                  onTap: _onPickupDatePressed,
                ),
              ),
              SellLabeled(label: SellTexts.slotLabel, child: _slotGrid(theme)),
            ],
          ),
        ),
      ),
      // 등록 버튼은 화면 맨 아래에 고정 (PRD 3-g)
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(_sidePadding, 8, _sidePadding, 12),
          child: FilledButton(
            key: const Key('sell_submit'),
            onPressed: _onSubmitPressed,
            child: const Text(SellTexts.submitButton),
          ),
        ),
      ),
    );
  }

  /// Vision AI 상자: 사진 상자 + 분석 결과 자리("분석 준비 중") (PRD 3-f)
  Widget _visionCard(ThemeData theme) {
    final colors = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    return SellBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  SellTexts.visionTitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                ),
                child: Text(SellTexts.visionBadge, style: muted),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              InkWell(
                key: const Key('sell_photo'),
                onTap: _onPhotoPressed,
                borderRadius: BorderRadius.circular(AppTheme.radius),
                child: Container(
                  width: _photoBox,
                  height: _photoBox,
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                    border: Border.all(
                      color: colors.primary.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.photo_camera_outlined, color: colors.primary),
                      const SizedBox(height: 4),
                      Text(SellTexts.photoCount(false), style: muted),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(SellTexts.visionDescription, style: muted)),
            ],
          ),
        ],
      ),
    );
  }

  /// 카테고리 칩 5개 중 하나 (회원가입 관심 품목과 같은 칩)
  Widget _categoryChips() => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final category in SellTexts.categories)
        ChoiceChip(
          key: Key('sell_category_$category'),
          label: Text(SellTexts.categoryChipLabel(category)),
          selected: _category == category,
          onSelected: (_) => setState(() => _category = category),
        ),
    ],
  );

  Widget _originPriceField() => SellLabeled(
    label: SellTexts.originPriceLabel,
    child: _numberField('sell_origin_price', _originPriceController),
  );

  /// D-Day 타임세일 상자. 정가 탭에서는 흐리게, 누를 수 없다 (PRD 3-c, 3-d)
  Widget _timesaleBox(ThemeData theme) {
    final colors = theme.colorScheme;
    final on = _isTimesale;
    return SellBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  SellTexts.timesaleTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: on ? null : colors.onSurfaceVariant,
                  ),
                ),
              ),
              // 전시 소품은 켜진 채 고정, 전시 자재는 꺼진 채 누를 수 없다
              Switch(
                key: const Key('sell_timesale_switch'),
                value: on,
                onChanged: on ? (_) {} : null,
              ),
            ],
          ),
          Text(
            on ? SellTexts.timesaleOn : SellTexts.timesaleOff,
            style: theme.textTheme.bodySmall?.copyWith(
              color: on ? colors.primary : colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          SellLabeled(
            label: SellTexts.deadlineLabel,
            child: SellPickerField(
              key: const Key('sell_deadline'),
              text: !on
                  ? SellTexts.notAvailable
                  : (_deadline == null
                        ? null
                        : SellFormat.dateTime(_deadline!)),
              hint: SellTexts.deadlineHint,
              icon: on ? Icons.calendar_today_outlined : Icons.lock_outline,
              onTap: on ? _onDeadlinePressed : null,
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (index, (key, label, controller)) in [
                (
                  'sell_start_price',
                  SellTexts.startPriceLabel,
                  _startPriceController,
                ),
                (
                  'sell_min_price',
                  SellTexts.minPriceLabel,
                  _minPriceController,
                ),
                ('sell_drop', SellTexts.dropLabel, _dropController),
              ].indexed) ...[
                if (index > 0) const SizedBox(width: 8),
                Expanded(
                  child: SellLabeled(
                    label: label,
                    bottomGap: 0,
                    child: _numberField(key, controller, enabled: on),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  /// 수거 시간 칩: 한 줄에 3개, 여러 개 고르기 (PRD 3-e)
  Widget _slotGrid(ThemeData theme) => LayoutBuilder(
    builder: (context, constraints) {
      final width = (constraints.maxWidth - _slotGap * 2) / 3;
      return Wrap(
        spacing: _slotGap,
        runSpacing: _slotGap,
        children: [
          for (final hour in SellTexts.slotHours)
            SizedBox(
              width: width,
              child: SellSlotChip(
                key: Key('sell_slot_$hour'),
                label: SellFormat.slot(hour),
                selected: _slots.contains(hour),
                onTap: _isPastSlot(hour) ? null : () => _toggleSlot(hour),
              ),
            ),
        ],
      );
    },
  );

  /// 숫자 칸. 가격 칸은 세 자리마다 쉼표(PRD 10-8), 수량 칸은 숫자만.
  Widget _numberField(
    String key,
    TextEditingController controller, {
    String unit = SellTexts.unitWon,
    bool enabled = true,
  }) => TextField(
    key: Key(key),
    controller: controller,
    enabled: enabled,
    keyboardType: TextInputType.number,
    textInputAction: TextInputAction.next,
    inputFormatters: [
      if (unit == SellTexts.unitWon)
        const CommaInputFormatter()
      else ...[
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(SellTexts.quantityMaxDigits),
      ],
    ],
    decoration: InputDecoration(
      hintText: enabled ? null : SellTexts.disabledValue,
      suffixText: enabled ? unit : null,
    ),
  );

  /// 두 칸 나란히. 오른쪽이 없으면 왼쪽만 반 너비로.
  Widget _pair(Widget left, Widget? right) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: left),
      const SizedBox(width: 12),
      Expanded(child: right ?? const SizedBox.shrink()),
    ],
  );
}
