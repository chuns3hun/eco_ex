import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/formatters.dart';
import '../../features/sell/sell_provider.dart';
import '../../models/material_category.dart';
import '../../models/material_create_request.dart';
import '../../models/picked_photo.dart';
import '../../models/sale_type.dart';
import '../signup/signup_widgets.dart';
import 'sell_complete_screen.dart';
import 'sell_sections.dart';

/// 사진을 골라 돌려주는 함수. 테스트에서는 가짜 사진을 돌려주는 함수로 바꿔 넣는다.
typedef PhotoPicker = Future<PickedPhoto?> Function(BuildContext context);

/// 판매 상품 등록 화면
/// - 위쪽 탭: 전시 소품(타임세일, TIMESALE) / 전시 자재(정가, FIXED)
/// - 폼만 스크롤되고, 맨 아래 "상품 등록하기" 버튼은 고정
/// - 등록: 입력 검사 → SellProvider.submit (① 자재 등록 → ② 수거 슬롯 등록) → 등록 완료 화면
class SellScreen extends StatefulWidget {
  const SellScreen({super.key});

  /// 테스트에서 카메라·갤러리 대신 가짜 사진을 돌려줄 때만 넣는다. (평소에는 null)
  static PhotoPicker? testPhotoPicker;

  @override
  State<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends State<SellScreen> {
  static const _slotHours = [9, 10, 11, 12, 13, 14, 15, 16, 17];

  final _formKey = GlobalKey<FormState>();
  final _scroll = ScrollController();

  SaleType _saleType = SaleType.timesale;
  PickedPhoto? _photo;
  MaterialCategory? _category;
  DateTime? _deadline; // 한국 시각
  DateTime? _pickupDate; // 한국 날짜 (시각 0시)
  final Set<int> _selectedHours = {};

  // 칸 아래 빨간 안내 (TextFormField가 아닌 것들)
  String? _photoError;
  String? _categoryError;
  String? _slotError;

  final _name = TextEditingController();
  final _quantity = TextEditingController();
  final _weight = TextEditingController();
  final _price = TextEditingController(); // 정가
  final _startPrice = TextEditingController(); // 타임세일 시작가 (위쪽 칸과 카드가 같이 씀)
  final _originPrice = TextEditingController();
  final _minPrice = TextEditingController();
  final _dropPerHour = TextEditingController();
  final _deadlineText = TextEditingController();
  final _location = TextEditingController();
  final _pickupDateText = TextEditingController();

  bool get _isTimesale => _saleType == SaleType.timesale;

  @override
  void dispose() {
    for (final c in [
      _name,
      _quantity,
      _weight,
      _price,
      _startPrice,
      _originPrice,
      _minPrice,
      _dropPerHour,
      _deadlineText,
      _location,
      _pickupDateText,
    ]) {
      c.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  /// 아래 고정 버튼을 가리지 않게, 버튼 위에 떠 있는(floating) 안내를 보여 준다.
  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 80),
        ),
      );
  }

  // ───────────────────────── 사진 ─────────────────────────

  Future<void> _pickPhoto() async {
    final picker = SellScreen.testPhotoPicker ?? _pickWithImagePicker;
    final PickedPhoto? photo;
    try {
      photo = await picker(context);
    } catch (e) {
      // 카메라·갤러리 권한 거부, 파일 읽기 실패 등.
      // 화면에는 쉬운 안내를 보여 주고, 실제 오류는 개발용 로그에 남긴다.
      debugPrint('사진 선택 오류: $e');
      if (mounted) _showMessage('사진을 불러오지 못했어요. 다시 시도해 주세요.');
      return;
    }
    if (photo == null || !mounted) return;

    if (!photo.hasAllowedExtension) {
      _showMessage('jpg, png, webp 사진만 올릴 수 있어요.');
      return;
    }
    if (photo.bytes.length > PickedPhoto.maxBytes) {
      _showMessage('사진은 10MB 이하만 올릴 수 있어요.');
      return;
    }
    setState(() {
      _photo = photo;
      _photoError = null;
    });
  }

  /// 아래에서 "카메라로 찍기 / 갤러리에서 고르기"를 고르게 한 뒤 image_picker로 사진을 받는다.
  static Future<PickedPhoto?> _pickWithImagePicker(BuildContext context) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('카메라로 찍기'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('갤러리에서 고르기'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return null;

    // 큰 사진은 줄여서 받는다. (서버 제한 10MB, 업로드 시간 단축)
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (file == null) return null;
    return PickedPhoto(fileName: file.name, bytes: await file.readAsBytes());
  }

  // ───────────────────────── 날짜·시간 ─────────────────────────

  DateTime get _todayKst {
    final now = Formatters.nowKst();
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> _pickDeadline() async {
    final today = _todayKst;
    final date = await showDatePicker(
      context: context,
      initialDate: _deadline ?? today.add(const Duration(days: 1)),
      firstDate: today,
      lastDate: today.add(const Duration(days: 60)),
      helpText: '마감 날짜',
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: _deadline == null
          ? const TimeOfDay(hour: 18, minute: 0)
          : TimeOfDay.fromDateTime(_deadline!),
      helpText: '마감 시각',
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
      _deadlineText.text = Formatters.dateTime(_deadline!);
    });
  }

  Future<void> _pickPickupDate() async {
    final today = _todayKst;
    final date = await showDatePicker(
      context: context,
      initialDate: _pickupDate ?? today.add(const Duration(days: 1)),
      firstDate: today,
      lastDate: today.add(const Duration(days: 60)),
      helpText: '수거 날짜',
    );
    if (date == null) return;

    setState(() {
      _pickupDate = DateTime(date.year, date.month, date.day);
      _pickupDateText.text = Formatters.date(_pickupDate!);
      // 날짜를 바꿔 이미 지난 시각이 된 슬롯은 선택에서 뺀다.
      _selectedHours.removeAll(_pastHours);
      _slotError = null;
    });
  }

  /// 고른 수거 날짜가 오늘이면, 이미 시작 시각이 지난 슬롯
  Set<int> get _pastHours {
    final date = _pickupDate;
    if (date == null) return const {};
    final now = Formatters.nowKst();
    return {
      for (final hour in _slotHours)
        if (!DateTime(date.year, date.month, date.day, hour).isAfter(now)) hour,
    };
  }

  void _toggleHour(int hour) {
    setState(() {
      if (!_selectedHours.remove(hour)) _selectedHours.add(hour);
      _slotError = null;
    });
  }

  // ───────────────────────── 입력 검사 ─────────────────────────

  static String? _required(String? v, String message) =>
      (v == null || v.trim().isEmpty) ? message : null;

  static int? _int(String text) => int.tryParse(text.trim());

  String? _validateQuantity(String? v) {
    final n = _int(v ?? '');
    return (n == null || n < 1) ? '1 이상' : null;
  }

  String? _validateWeight(String? v) {
    final text = v?.trim() ?? '';
    final ok = RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text);
    return (!ok || double.parse(text) <= 0) ? '0보다 크게' : null;
  }

  String? _validateSalePrice(String? v) {
    if (_int(v ?? '') == null) return '입력해 주세요';
    return null;
  }

  String? _validateMinPrice(String? v) {
    final min = _int(v ?? '');
    if (min == null) return '입력해 주세요';
    final start = _int(_startPrice.text);
    if (start != null && min > start) return '시작가 이하로';
    return null;
  }

  /// 시간당 하락폭: 1원 이상, 그리고 (시작가 − 최저가) 이하
  /// (한 시간 만에 최저가 아래로 떨어질 만큼 크면 타임세일 의미가 없으므로 막는다)
  String? _validateDropPerHour(String? v) {
    final drop = _int(v ?? '');
    if (drop == null || drop < 1) return '1원 이상';
    final start = _int(_startPrice.text);
    final min = _int(_minPrice.text);
    if (start != null && min != null && drop > start - min) {
      return '(시작가 − 최저가) 이하로';
    }
    return null;
  }

  String? _validateDeadline(String? _) {
    if (_deadline == null) return '마감 일시를 골라 주세요.';
    if (!_deadline!.isAfter(Formatters.nowKst())) return '마감 일시는 지금보다 뒤여야 해요.';
    return null;
  }

  /// 모든 칸을 검사한다. 통과하면 true.
  bool _validate() {
    final formOk = _formKey.currentState!.validate();
    final pickedHours = _selectedHours.difference(_pastHours);
    setState(() {
      _photoError = _photo == null ? '사진을 1장 올려 주세요.' : null;
      _categoryError = _category == null ? '카테고리를 골라 주세요.' : null;
      _slotError = pickedHours.isEmpty ? '수거 시간을 1개 이상 골라 주세요.' : null;
    });
    return formOk &&
        _photoError == null &&
        _categoryError == null &&
        _slotError == null;
  }

  MaterialCreateRequest _buildRequest() {
    return MaterialCreateRequest(
      saleType: _saleType,
      name: _name.text.trim(),
      category: _category!,
      quantity: _int(_quantity.text)!,
      weightKg: _weight.text.trim(),
      pickupLocation: _location.text.trim(),
      photo: _photo!,
      originPrice: _int(_originPrice.text),
      price: _isTimesale ? null : _int(_price.text),
      startPrice: _isTimesale ? _int(_startPrice.text) : null,
      minPrice: _isTimesale ? _int(_minPrice.text) : null,
      dropPerHour: _isTimesale ? _int(_dropPerHour.text) : null,
      startAt: _isTimesale ? Formatters.nowKst() : null, // 등록하는 순간
      deadline: _isTimesale ? _deadline : null,
    );
  }

  List<DateTime> get _pickupTimes {
    final date = _pickupDate!;
    final hours = _selectedHours.difference(_pastHours).toList()..sort();
    return [
      for (final h in hours) DateTime(date.year, date.month, date.day, h),
    ];
  }

  // ───────────────────────── 등록 ─────────────────────────

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_validate()) {
      _showMessage('입력한 내용을 확인해 주세요.');
      return;
    }

    final sell = context.read<SellProvider>();
    final success = await sell.submit(_buildRequest(), _pickupTimes);
    if (!mounted) return;

    if (success) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => SellCompleteScreen(
            material: sell.createdMaterial!,
            slots: sell.createdSlots,
          ),
        ),
      );
    } else if (sell.needsSlotRetry) {
      // ②만 실패: SnackBar는 아래 버튼을 가리므로 쓰지 않고,
      // 맨 위로 올려 안내 상자(실패 이유 포함)를 보여 준다.
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    } else {
      _showMessage(sell.errorMessage ?? '등록에 실패했습니다.');
    }
  }

  // ───────────────────────── 화면 ─────────────────────────

  @override
  Widget build(BuildContext context) {
    final sell = context.watch<SellProvider>();
    final loading = sell.isLoading;
    // 자재 등록(①)까지 끝났으면 자재 칸은 잠그고 수거 시간만 고칠 수 있게 한다.
    final materialLocked = loading || sell.needsSlotRetry;
    final scheduleEnabled = !loading;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        minimum: const EdgeInsets.only(bottom: 16),
        child: Column(
          children: [
            const _SellHeader(),
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (sell.needsSlotRetry) ...[
                        _SlotRetryBanner(
                          reason: loading ? null : sell.errorMessage,
                        ),
                        const SizedBox(height: 12),
                      ],
                      SellTypeTabs(
                        labels: [for (final t in SaleType.values) t.tabLabel],
                        selectedIndex: SaleType.values.indexOf(_saleType),
                        onChanged: materialLocked
                            ? null
                            : (i) => setState(
                                () => _saleType = SaleType.values[i],
                              ),
                      ),
                      const SizedBox(height: 16),
                      PhotoUploadCard(
                        photoBytes: _photo?.bytes,
                        onPick: materialLocked ? null : _pickPhoto,
                        errorText: _photoError,
                      ),
                      const SizedBox(height: 16),
                      // 상품명 | 수량 | 중량(kg)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 2,
                            child: _field(
                              '상품명',
                              _name,
                              hint: '상품 이름',
                              enabled: !materialLocked,
                              validator: (v) => _required(v, '입력해 주세요'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _field(
                              '수량',
                              _quantity,
                              hint: '0',
                              suffix: '개',
                              digits: true,
                              enabled: !materialLocked,
                              validator: _validateQuantity,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _field(
                              '중량(kg)',
                              _weight,
                              hint: '0',
                              decimal: true,
                              enabled: !materialLocked,
                              validator: _validateWeight,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Figma처럼 수량·중량 아래에 판매가 | 원가 (상품명 아래는 비움)
                      // - 전시 소품: "판매가 / 시작가" = 타임세일 시작 가격(start_price)
                      // - 전시 자재: "판매가 (고정가)" = 정가(price)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Spacer(flex: 2),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _field(
                              _isTimesale ? '판매가 / 시작가' : '판매가 (고정가)',
                              _isTimesale ? _startPrice : _price,
                              // 탭이 바뀌면 다른 칸이 되도록 key를 다르게 둔다.
                              key: ValueKey(_saleType),
                              hint: '0',
                              suffix: '원',
                              digits: true,
                              enabled: !materialLocked,
                              validator: _validateSalePrice,
                              onChanged: (_) =>
                                  setState(() {}), // 카드의 시작 가격도 다시 그리기
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _field(
                              '원가',
                              _originPrice,
                              hint: '선택',
                              suffix: '원',
                              digits: true,
                              enabled: !materialLocked,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const SignupLabel('카테고리'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final category in MaterialCategory.values)
                            CategoryChip(
                              label: category.label,
                              selected: _category == category,
                              onTap: materialLocked
                                  ? () {}
                                  : () => setState(() {
                                      _category = category;
                                      _categoryError = null;
                                    }),
                            ),
                        ],
                      ),
                      SellErrorText(_categoryError),
                      const SizedBox(height: 16),
                      TimeSaleCard(
                        isTimesale: _isTimesale,
                        enabled: !materialLocked,
                        deadlineController: _deadlineText,
                        startPriceController: _startPrice,
                        minPriceController: _minPrice,
                        dropPerHourController: _dropPerHour,
                        onPickDeadline: _pickDeadline,
                        deadlineValidator: _validateDeadline,
                        minPriceValidator: _validateMinPrice,
                        dropPerHourValidator: _validateDropPerHour,
                      ),
                      const SizedBox(height: 16),
                      PickupSection(
                        locationController: _location,
                        dateController: _pickupDateText,
                        onPickDate: _pickPickupDate,
                        slotHours: _slotHours,
                        selectedHours: _selectedHours,
                        disabledHours: _pastHours,
                        onToggleHour: _toggleHour,
                        locationEnabled: !materialLocked,
                        scheduleEnabled: scheduleEnabled,
                        locationValidator: (v) =>
                            _required(v, '수거 장소를 입력해 주세요.'),
                        dateValidator: (_) =>
                            _pickupDate == null ? '수거 날짜를 골라 주세요.' : null,
                        slotErrorText: _slotError,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: loading ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    disabledBackgroundColor: AppColors.primary.withValues(
                      alpha: 0.7,
                    ),
                    disabledForegroundColor: Colors.white,
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : Text(sell.needsSlotRetry ? '수거 시간 다시 등록' : '상품 등록하기'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    Key? key,
    required String hint,
    String? suffix,
    bool digits = false,
    bool decimal = false,
    bool enabled = true,
    FormFieldValidator<String>? validator,
    ValueChanged<String>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SignupLabel(label),
        SignupTextField(
          key: key,
          hint: hint,
          controller: controller,
          suffixText: suffix,
          enabled: enabled,
          validator: validator,
          onChanged: onChanged,
          keyboardType: decimal
              ? const TextInputType.numberWithOptions(decimal: true)
              : digits
              ? TextInputType.number
              : null,
          inputFormatters: decimal
              ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))]
              : digits
              ? [FilteringTextInputFormatter.digitsOnly]
              : null,
        ),
      ],
    );
  }
}

/// ①은 됐는데 ②가 실패했을 때 위쪽에 보여 주는 안내
class _SlotRetryBanner extends StatelessWidget {
  const _SlotRetryBanner({this.reason});

  final String? reason; // 서버가 알려 준 실패 이유

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.shade300),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: Colors.orange, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '자재는 등록됐지만 수거 시간 등록에 실패했어요.',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                if (reason != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    reason!,
                    style: const TextStyle(fontSize: 12, height: 1.4),
                  ),
                ],
                const SizedBox(height: 4),
                const Text(
                  '수거 날짜와 시간을 확인한 뒤 "수거 시간 다시 등록"을 눌러 주세요.',
                  style: TextStyle(fontSize: 12, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 위쪽 제목 줄: 뒤로 가기, 제목·부제, EcoEx
class _SellHeader extends StatelessWidget {
  const _SellHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(8, 8, 20, 12),
      child: Row(
        children: [
          IconButton(
            tooltip: '뒤로 가기',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back),
            style: IconButton.styleFrom(backgroundColor: AppColors.surface),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '판매 상품 등록',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 2),
                Text(
                  '사진부터 수거 일정까지 한 번에',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Text(
            'EcoEx',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}
