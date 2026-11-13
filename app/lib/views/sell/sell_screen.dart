import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_theme.dart';
import '../../models/signup_options.dart';
import 'sell_widgets.dart';

/// 판매 방식 탭. 3단계에서 models/material.dart의 SaleType으로 옮긴다.
enum _SaleTab { timesale, fixed }

/// 판매 상품 등록 화면. (판매 등록 PRD 3장, 4장)
/// Figma: docs/figma/sell_timesale.png, sell_fixed.png
/// 2단계(레이아웃): 탭 전환, 입력 칸·타임세일 상자·시간 칩 모양까지.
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
  static const int _priceMaxDigits = 9; // 999,999,999원 (PRD 10-22)
  static const int _quantityMaxDigits = 5;

  // 화면 글자: 3단계에서 models/sell_texts.dart로 옮긴다
  static const String _title = '판매 상품 등록';
  static const String _subtitle = '사진부터 수거 일정까지 한 번에';
  static const String _logo = 'EcoEx';
  static const Map<_SaleTab, String> _tabLabels = {
    _SaleTab.timesale: '전시 소품',
    _SaleTab.fixed: '전시 자재',
  };
  static const String _visionTitle = 'Vision AI 이미지 업로드';
  static const String _visionBadge = '분석 준비 중';
  static const String _visionDescription = '사진 분석은 준비 중이에요.\n카테고리를 직접 골라 주세요.';
  static const String _photoCount = '0 / 1';
  static const String _nameLabel = '상품명';
  static const String _nameHint = '예: 화이트 라운지 체어 4개 세트';
  static const String _categoryLabel = '카테고리';
  static const String _quantityLabel = '수량';
  static const String _weightLabel = '중량(kg)';
  static const String _priceLabel = '판매가 (고정가)';
  static const String _originPriceLabel = '원가';
  static const String _timesaleTitle = 'D-Day 타임세일';
  static const String _timesaleOn = '소품은 시간에 따라 가격을 자동으로 낮출 수 있어요.';
  static const String _timesaleOff = '전시 자재는 고정가 상품으로 타임세일을 사용할 수 없어요.';
  static const String _deadlineLabel = '마감 일시';
  static const String _deadlineHint = '마감 일시를 선택해 주세요';
  static const String _notAvailable = '설정 불가';
  static const String _startPriceLabel = '시작 가격';
  static const String _minPriceLabel = '최저 가격';
  static const String _dropLabel = '시간당 하락폭';
  static const String _locationLabel = '수거 장소';
  static const String _locationHint = '예: KINTEX 제2전시장 4홀';
  static const String _pickupDateLabel = '수거 날짜';
  static const String _pickupDateHint = '수거 날짜를 선택해 주세요';
  static const String _slotLabel = '수거 시간 슬롯 · 복수 선택';
  static const String _submit = '상품 등록하기';
  static const String _unitCount = '개';
  static const String _unitWon = '원';
  static const String _disabledValue = '—';

  /// 수거 시간 칩: 09:00~18:00, 1시간씩 (PRD 10-4). 3단계에서 sell_texts로 옮긴다.
  static const List<int> _slotHours = [9, 10, 11, 12, 13, 14, 15, 16, 17];

  _SaleTab _tab = _SaleTab.timesale; // 처음에는 전시 소품 (PRD 10-3)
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

  bool get _isTimesale => _tab == _SaleTab.timesale;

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
            Text(_title, style: theme.textTheme.titleLarge),
            Text(
              _subtitle,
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
              _logo,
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
              SegmentedButton<_SaleTab>(
                key: const Key('sell_tab'),
                showSelectedIcon: false,
                segments: [
                  for (final tab in _SaleTab.values)
                    ButtonSegment(value: tab, label: Text(_tabLabels[tab]!)),
                ],
                selected: {_tab},
                onSelectionChanged: (selected) =>
                    setState(() => _tab = selected.first),
              ),
              const SizedBox(height: _fieldGap),
              _visionCard(theme),
              const SizedBox(height: _fieldGap),
              SellLabeled(
                label: _nameLabel,
                child: TextField(
                  key: const Key('sell_name'),
                  controller: _nameController,
                  maxLength: 100,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    hintText: _nameHint,
                    counterText: '',
                  ),
                ),
              ),
              SellLabeled(label: _categoryLabel, child: _categoryChips()),
              _pair(
                SellLabeled(
                  label: _quantityLabel,
                  child: _numberField(
                    'sell_quantity',
                    _quantityController,
                    unit: _unitCount,
                    maxDigits: _quantityMaxDigits,
                  ),
                ),
                SellLabeled(
                  label: _weightLabel,
                  child: TextField(
                    key: const Key('sell_weight'),
                    controller: _weightController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    // 숫자와 점 하나, 소수 둘째 자리까지 (PRD 10-22)
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d{0,6}(\.\d{0,2})?'),
                      ),
                    ],
                    decoration: const InputDecoration(suffixText: 'kg'),
                  ),
                ),
              ),
              // 정가 탭만 판매가 칸이 있다. 타임세일 탭은 원가만 (PRD 10-6)
              _pair(
                _isTimesale
                    ? _originPriceField()
                    : SellLabeled(
                        label: _priceLabel,
                        child: _numberField('sell_price', _priceController),
                      ),
                _isTimesale ? null : _originPriceField(),
              ),
              _timesaleBox(theme),
              const SizedBox(height: _fieldGap),
              SellLabeled(
                label: _locationLabel,
                child: TextField(
                  key: const Key('sell_location'),
                  controller: _locationController,
                  maxLength: 255,
                  decoration: const InputDecoration(
                    hintText: _locationHint,
                    counterText: '',
                  ),
                ),
              ),
              SellLabeled(
                label: _pickupDateLabel,
                child: SellPickerField(
                  key: const Key('sell_pickup_date'),
                  text: _pickupDate == null ? null : _dateText(_pickupDate!),
                  hint: _pickupDateHint,
                  icon: Icons.expand_more,
                  onTap: _onPickupDatePressed,
                ),
              ),
              SellLabeled(label: _slotLabel, child: _slotGrid(theme)),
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
            child: const Text(_submit),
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
                  _visionTitle,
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
                child: Text(_visionBadge, style: muted),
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
                      Text(_photoCount, style: muted),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(_visionDescription, style: muted)),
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
      for (final category in SignupOptions.categories)
        ChoiceChip(
          key: Key('sell_category_$category'),
          label: Text(SignupOptions.categoryChipLabel(category)),
          selected: _category == category,
          onSelected: (_) => setState(() => _category = category),
        ),
    ],
  );

  Widget _originPriceField() => SellLabeled(
    label: _originPriceLabel,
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
                  _timesaleTitle,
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
            on ? _timesaleOn : _timesaleOff,
            style: theme.textTheme.bodySmall?.copyWith(
              color: on ? colors.primary : colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          SellLabeled(
            label: _deadlineLabel,
            child: SellPickerField(
              key: const Key('sell_deadline'),
              text: !on
                  ? _notAvailable
                  : (_deadline == null ? null : _dateTimeText(_deadline!)),
              hint: _deadlineHint,
              icon: on ? Icons.calendar_today_outlined : Icons.lock_outline,
              onTap: on ? _onDeadlinePressed : null,
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (index, (key, label, controller)) in [
                ('sell_start_price', _startPriceLabel, _startPriceController),
                ('sell_min_price', _minPriceLabel, _minPriceController),
                ('sell_drop', _dropLabel, _dropController),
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
          for (final hour in _slotHours)
            SizedBox(
              width: width,
              child: SellSlotChip(
                key: Key('sell_slot_$hour'),
                label: _slotText(hour),
                selected: _slots.contains(hour),
                onTap: _isPastSlot(hour) ? null : () => _toggleSlot(hour),
              ),
            ),
        ],
      );
    },
  );

  /// 숫자만 받는 칸 (가격 칸의 쉼표는 3단계에서 더한다)
  Widget _numberField(
    String key,
    TextEditingController controller, {
    String unit = _unitWon,
    int maxDigits = _priceMaxDigits,
    bool enabled = true,
  }) => TextField(
    key: Key(key),
    controller: controller,
    enabled: enabled,
    keyboardType: TextInputType.number,
    textInputAction: TextInputAction.next,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(maxDigits),
    ],
    decoration: InputDecoration(
      hintText: enabled ? null : _disabledValue,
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

  // 날짜 글자: 3단계에서 sell_provider.dart로 옮긴다
  static const List<String> _weekdays = ['월', '화', '수', '목', '금', '토', '일'];
  static String _two(int n) => n.toString().padLeft(2, '0');
  static String _dateText(DateTime d) =>
      '${d.month}월 ${d.day}일 (${_weekdays[d.weekday - 1]})';
  static String _dateTimeText(DateTime d) =>
      '${d.year}.${_two(d.month)}.${_two(d.day)} '
      '(${_weekdays[d.weekday - 1]}) · ${_two(d.hour)}:${_two(d.minute)}';
  static String _slotText(int hour) => '${_two(hour)}:00~${_two(hour + 1)}:00';
}
