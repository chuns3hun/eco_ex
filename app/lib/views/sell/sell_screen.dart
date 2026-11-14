import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/app_format.dart';
import '../../core/app_theme.dart';
import '../../features/auth/auth_provider.dart';
import '../../features/sell/photo_picker.dart';
import '../../features/sell/sell_provider.dart';
import '../../features/sell/sell_service.dart';
import '../../models/material.dart';
import '../../models/sell_texts.dart';
import 'sell_complete_screen.dart';
import 'sell_widgets.dart';

/// 판매 상품 등록 화면. (판매 등록 PRD 3장, 4장)
/// Figma: docs/figma/sell_timesale.png, sell_fixed.png
/// 화면 글자는 SellTexts, 숫자·날짜 모양은 AppFormat, 상태와 칸 검사는 SellProvider.
class SellScreen extends StatelessWidget {
  const SellScreen({
    super.key,
    this.sellService,
    this.photoPicker = const PhotoPicker(),
    this.now,
  });

  /// 테스트에서 바꿔 끼운다. 없으면 로그인한 기업 회원을 더미 판매자로 쓴다 (PRD 10-18)
  final SellService? sellService;
  final PhotoPicker photoPicker;
  final DateTime Function()? now;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<SellProvider>(
      create: (context) {
        final auth = sellService == null ? context.read<AuthProvider>() : null;
        return SellProvider(
          service:
              sellService ??
              SellService(
                dummySeller: (id: auth?.memberId ?? 0, name: auth?.name ?? ''),
              ),
          now: now,
        );
      },
      child: _SellView(photoPicker: photoPicker),
    );
  }
}

class _SellView extends StatefulWidget {
  const _SellView({required this.photoPicker});

  final PhotoPicker photoPicker;

  @override
  State<_SellView> createState() => _SellViewState();
}

class _SellViewState extends State<_SellView> {
  // 배치 숫자 (Figma 기준)
  static const double _sidePadding = 16;
  static const double _fieldGap = SellLabeled.fieldGap;
  static const double _photoBox = 88;
  static const double _slotGap = 8;
  static const double _loadingSize = 22;

  final _nameController = TextEditingController();
  final _quantityController = TextEditingController();
  final _weightController = TextEditingController();
  final _priceController = TextEditingController();
  final _originPriceController = TextEditingController();
  final _startPriceController = TextEditingController();
  final _minPriceController = TextEditingController();
  final _dropController = TextEditingController();
  final _locationController = TextEditingController();

  /// 첫 번째 틀린 칸으로 스크롤하기 위한 칸 위치표 (PRD 10-24)
  final Map<SellField, GlobalKey> _fieldKeys = {
    for (final field in SellField.values) field: GlobalKey(),
  };

  SellProvider get _provider => context.read<SellProvider>();

  List<TextEditingController> get _controllers => [
    _nameController,
    _quantityController,
    _weightController,
    _priceController,
    _originPriceController,
    _startPriceController,
    _minPriceController,
    _dropController,
    _locationController,
  ];

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  SellForm get _form => SellForm(
    name: _nameController.text,
    quantity: _quantityController.text,
    weight: _weightController.text,
    price: _priceController.text,
    originPrice: _originPriceController.text,
    startPrice: _startPriceController.text,
    minPrice: _minPriceController.text,
    drop: _dropController.text,
    location: _locationController.text,
  );

  Future<void> _onSubmitPressed() async {
    FocusScope.of(context).unfocus();
    final provider = _provider;
    final result = await provider.submit(_form);
    if (!mounted) return;
    if (result == null) {
      // 첫 번째 틀린 칸으로 스크롤 (PRD 3-g)
      final target = _fieldKeys[provider.firstError]?.currentContext;
      if (target != null && target.mounted) {
        await Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 300),
        );
      }
      return;
    }
    // 완료 화면으로 바꿔 치운다. 메인 탭은 true를 받아 홈 탭으로 바뀐다 (PRD 10-17)
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) =>
            SellCompleteScreen(material: result.material, slots: result.slots),
      ),
      result: true,
    );
  }

  /// 사진 상자: [카메라] [갤러리] 시트 (PRD 10-20)
  Future<void> _onPhotoPressed() async {
    final source = await showModalBottomSheet<PhotoSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const Key('sell_photo_camera'),
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text(SellTexts.photoFromCamera),
              onTap: () => Navigator.pop(context, PhotoSource.camera),
            ),
            ListTile(
              key: const Key('sell_photo_gallery'),
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text(SellTexts.photoFromGallery),
              onTap: () => Navigator.pop(context, PhotoSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return; // 취소
    try {
      final path = await widget.photoPicker.pick(source);
      if (path != null) _provider.setPhoto(path);
    } on PhotoPickException {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(SellTexts.photoFailed),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  /// 날짜는 오늘부터 1년 뒤까지 (PRD 10-21)
  Future<DateTime?> _pickDate(DateTime? initial) {
    final today = _provider.today;
    return showDatePicker(
      context: context,
      initialDate: initial ?? today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
  }

  Future<void> _onDeadlinePressed() async {
    final current = _provider.deadline;
    final date = await _pickDate(current);
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: current == null
          ? const TimeOfDay(hour: 18, minute: 0)
          : TimeOfDay.fromDateTime(current),
    );
    if (time == null) return;
    _provider.setDeadline(
      DateTime(date.year, date.month, date.day, time.hour, time.minute),
    );
  }

  Future<void> _onPickupDatePressed() async {
    final date = await _pickDate(_provider.pickupDate);
    if (date != null) _provider.setPickupDate(date);
  }

  /// 나가기: 입력한 것이 있으면 확인 창 (PRD 3-j). 로딩 중에는 나가지 않는다.
  Future<void> _onPopInvoked(bool didPop, Object? _) async {
    if (didPop) return;
    final provider = _provider;
    if (provider.isLoading) return;
    final hasInput =
        provider.hasSelection || _controllers.any((c) => c.text.isNotEmpty);
    // 입력한 것이 없으면 바로 나간다
    if (!hasInput) {
      Navigator.of(context).pop();
      return;
    }
    // 있으면 확인 창: 나가기를 누르면 true
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: const Text(SellTexts.leaveTitle),
        actions: [
          TextButton(
            key: const Key('sell_leave_stay'),
            onPressed: () => Navigator.pop(context, false),
            child: const Text(SellTexts.leaveStay),
          ),
          TextButton(
            key: const Key('sell_leave_confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text(SellTexts.leaveConfirm),
          ),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final provider = context.watch<SellProvider>();
    final formError = provider.formError;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: _onPopInvoked,
      child: Scaffold(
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
          // 로딩 중에는 입력을 막는다 (두 번 요청 방지, PRD 3-g)
          child: AbsorbPointer(
            absorbing: provider.isLoading,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                _sidePadding,
                4,
                _sidePadding,
                24,
              ),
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
                    selected: {provider.saleType},
                    onSelectionChanged: (selected) =>
                        provider.selectSaleType(selected.first),
                  ),
                  const SizedBox(height: _fieldGap),
                  _visionCard(theme, provider),
                  const SizedBox(height: _fieldGap),
                  _textField(
                    provider,
                    SellField.name,
                    SellTexts.nameLabel,
                    _nameController,
                    hint: SellTexts.nameHint,
                    maxLength: SellTexts.nameMaxLength,
                  ),
                  SellLabeled(
                    key: _fieldKeys[SellField.category],
                    label: SellTexts.categoryLabel,
                    child: _categoryChips(provider),
                  ),
                  _pair(
                    _numberField(
                      provider,
                      SellField.quantity,
                      SellTexts.quantityLabel,
                      _quantityController,
                      unit: SellTexts.unitCount,
                    ),
                    _textField(
                      provider,
                      SellField.weight,
                      SellTexts.weightLabel,
                      _weightController,
                      unit: SellTexts.unitKg,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [weightInputFormatter],
                    ),
                  ),
                  // 정가 탭만 판매가 칸이 있다. 타임세일 탭은 원가만 (PRD 10-6)
                  _pair(
                    provider.isTimesale
                        ? _originPriceField(provider)
                        : _numberField(
                            provider,
                            SellField.price,
                            SellTexts.priceLabel,
                            _priceController,
                          ),
                    provider.isTimesale ? null : _originPriceField(provider),
                  ),
                  _timesaleBox(theme, provider),
                  const SizedBox(height: _fieldGap),
                  _textField(
                    provider,
                    SellField.location,
                    SellTexts.locationLabel,
                    _locationController,
                    hint: SellTexts.locationHint,
                    maxLength: SellTexts.locationMaxLength,
                  ),
                  SellLabeled(
                    key: _fieldKeys[SellField.pickupDate],
                    label: SellTexts.pickupDateLabel,
                    child: SellPickerField(
                      key: const Key('sell_pickup_date'),
                      text: provider.pickupDate == null
                          ? null
                          : AppFormat.date(provider.pickupDate!),
                      hint: SellTexts.pickupDateHint,
                      icon: Icons.expand_more,
                      onTap: _onPickupDatePressed,
                      error: provider.errorOf(SellField.pickupDate),
                    ),
                  ),
                  SellLabeled(
                    key: _fieldKeys[SellField.slots],
                    label: SellTexts.slotLabel,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _slotGrid(provider),
                        SellFieldMessage(
                          error: provider.errorOf(SellField.slots),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // 등록 버튼은 화면 맨 아래에 고정 (PRD 3-g)
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              _sidePadding,
              8,
              _sidePadding,
              12,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 서버 연결 실패 등은 등록 버튼 위 (PRD 3-h)
                if (formError != null) ...[
                  Text(
                    formError,
                    key: const Key('sell_form_error'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.error,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                FilledButton(
                  key: const Key('sell_submit'),
                  // 로딩 중에도 초록을 유지하고, 다시 누르면 무시한다
                  onPressed: _onSubmitPressed,
                  child: provider.isLoading
                      ? SizedBox.square(
                          dimension: _loadingSize,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: colors.onPrimary,
                          ),
                        )
                      : const Text(SellTexts.submitButton),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Vision AI 상자: 사진 상자 + 분석 결과 자리("분석 준비 중") (PRD 3-f)
  Widget _visionCard(ThemeData theme, SellProvider provider) {
    final colors = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final photoPath = provider.photoPath;
    final radius = BorderRadius.circular(AppTheme.radius);
    return SellBox(
      key: _fieldKeys[SellField.photo],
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
                  borderRadius: radius,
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
                borderRadius: radius,
                child: Container(
                  width: _photoBox,
                  height: _photoBox,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.06),
                    borderRadius: radius,
                    border: Border.all(
                      color: provider.errorOf(SellField.photo) == null
                          ? colors.primary.withValues(alpha: 0.6)
                          : colors.error,
                    ),
                  ),
                  // 고른 사진은 작은 미리보기로 (PRD 3-b)
                  child: photoPath != null
                      ? Image.file(
                          File(photoPath),
                          key: const Key('sell_photo_preview'),
                          fit: BoxFit.cover,
                          // 파일을 읽지 못하면 깨진 사진 아이콘
                          errorBuilder: (_, _, _) => Icon(
                            Icons.broken_image_outlined,
                            color: colors.onSurfaceVariant,
                          ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.photo_camera_outlined,
                              color: colors.primary,
                            ),
                            const SizedBox(height: 4),
                            Text(SellTexts.photoCount, style: muted),
                          ],
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(SellTexts.visionDescription, style: muted)),
            ],
          ),
          SellFieldMessage(error: provider.errorOf(SellField.photo)),
        ],
      ),
    );
  }

  /// 카테고리 칩 5개 중 하나 (회원가입 관심 품목과 같은 칩)
  Widget _categoryChips(SellProvider provider) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final category in SellTexts.categories)
            ChoiceChip(
              key: Key('sell_category_$category'),
              label: Text(SellTexts.categoryChipLabel(category)),
              selected: provider.category == category,
              onSelected: (_) => provider.selectCategory(category),
            ),
        ],
      ),
      SellFieldMessage(error: provider.errorOf(SellField.category)),
    ],
  );

  Widget _originPriceField(SellProvider provider) => _numberField(
    provider,
    SellField.originPrice,
    SellTexts.originPriceLabel,
    _originPriceController,
  );

  /// D-Day 타임세일 상자. 정가 탭에서는 흐리게, 누를 수 없다 (PRD 3-c, 3-d)
  Widget _timesaleBox(ThemeData theme, SellProvider provider) {
    final colors = theme.colorScheme;
    final on = provider.isTimesale;
    final deadline = provider.deadline;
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
            key: _fieldKeys[SellField.deadline],
            label: SellTexts.deadlineLabel,
            child: SellPickerField(
              key: const Key('sell_deadline'),
              text: !on
                  ? SellTexts.notAvailable
                  : (deadline == null ? null : AppFormat.dateTime(deadline)),
              hint: SellTexts.deadlineHint,
              icon: on ? Icons.calendar_today_outlined : Icons.lock_outline,
              onTap: on ? _onDeadlinePressed : null,
              error: on ? provider.errorOf(SellField.deadline) : null,
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 시작 가격 · 최저 가격 · 시간당 하락폭 세 칸을 나란히
              Expanded(
                child: _numberField(
                  provider,
                  SellField.startPrice,
                  SellTexts.startPriceLabel,
                  _startPriceController,
                  enabled: on,
                  bottomGap: 0,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _numberField(
                  provider,
                  SellField.minPrice,
                  SellTexts.minPriceLabel,
                  _minPriceController,
                  enabled: on,
                  bottomGap: 0,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _numberField(
                  provider,
                  SellField.drop,
                  SellTexts.dropLabel,
                  _dropController,
                  enabled: on,
                  bottomGap: 0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 수거 시간 칩: 한 줄에 3개, 여러 개 고르기 (PRD 3-e)
  Widget _slotGrid(SellProvider provider) => LayoutBuilder(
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
                label: AppFormat.slot(hour),
                selected: provider.slots.contains(hour),
                onTap: provider.isPastSlot(hour)
                    ? null
                    : () => provider.toggleSlot(hour),
              ),
            ),
        ],
      );
    },
  );

  /// 이름표 + 글자 칸 (칸 아래에 오류 안내, 고치면 그 칸 안내만 지움)
  Widget _textField(
    SellProvider provider,
    SellField field,
    String label,
    TextEditingController controller, {
    String? hint,
    String? unit,
    int? maxLength,
    bool enabled = true,
    double bottomGap = _fieldGap,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
  }) => SellLabeled(
    key: _fieldKeys[field],
    label: label,
    bottomGap: bottomGap,
    child: TextField(
      key: Key('sell_${field.name}'), // 테스트에서 칸을 찾는 이름 (예: sell_originPrice)
      controller: controller,
      enabled: enabled,
      maxLength: maxLength,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      textInputAction: TextInputAction.next,
      onChanged: (_) => provider.clearError(field),
      decoration: InputDecoration(
        hintText: enabled ? hint : SellTexts.disabledValue,
        suffixText: enabled ? unit : null,
        counterText: '',
        errorText: enabled ? provider.errorOf(field) : null,
        errorMaxLines: 3,
      ),
    ),
  );

  /// 숫자 칸. 가격 칸은 세 자리마다 쉼표(PRD 10-8), 수량 칸은 숫자만.
  Widget _numberField(
    SellProvider provider,
    SellField field,
    String label,
    TextEditingController controller, {
    String unit = SellTexts.unitWon,
    bool enabled = true,
    double bottomGap = _fieldGap,
  }) => _textField(
    provider,
    field,
    label,
    controller,
    unit: unit,
    enabled: enabled,
    bottomGap: bottomGap,
    keyboardType: TextInputType.number,
    inputFormatters: [
      if (unit == SellTexts.unitWon)
        const CommaInputFormatter()
      else ...[
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(SellTexts.quantityMaxDigits),
      ],
    ],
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
