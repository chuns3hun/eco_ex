import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../core/api_client.dart';
import '../../models/material.dart';
import '../../models/sell_texts.dart';
import 'sell_service.dart';

/// 화면의 칸. 화면 위에서부터의 순서다 (첫 번째 틀린 칸으로 스크롤, PRD 10-24).
/// [serverName]은 v1 서버 400 칸별 오류의 칸 이름 (PRD 5장)
enum SellField {
  photo('photo'),
  name('name'),
  category('category'),
  quantity('quantity'),
  weight('weight_kg'),
  price('price'),
  originPrice('origin_price'),
  deadline('deadline'),
  startPrice('start_price'),
  minPrice('min_price'),
  drop('drop_per_hour'),
  location('pickup_location'),
  pickupDate(null),
  slots('pickup_times');

  const SellField(this.serverName);

  final String? serverName;

  static SellField? fromServer(String name) =>
      values.where((field) => field.serverName == name).firstOrNull;
}

/// 화면의 글자 칸 값 (입력 칸 컨트롤러는 화면에 둔다. 회원가입과 같은 방식)
class SellForm {
  const SellForm({
    this.name = '',
    this.quantity = '',
    this.weight = '',
    this.price = '',
    this.originPrice = '',
    this.startPrice = '',
    this.minPrice = '',
    this.drop = '',
    this.location = '',
  });

  final String name, quantity, weight, price, originPrice;
  final String startPrice, minPrice, drop, location;
}

/// 등록 결과: 완료 화면에 보여 줄 서버(더미) 응답 (PRD 10-25)
typedef SellResult = ({MaterialItem material, List<PickupSlot> slots});

/// 판매 상품 등록 화면 상태와 등록 이벤트. (판매 등록 PRD 3장)
/// 고르는 값(탭, 사진, 카테고리, 날짜, 시간), 칸별 오류, 로딩, 기억한 자재를 가진다.
class SellProvider extends ChangeNotifier {
  SellProvider({required this._service, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final SellService _service;

  /// 지금 시각 (테스트에서 정할 수 있다, PRD 10-23)
  final DateTime Function() _now;

  SaleType _saleType = SaleType.timesale; // 처음에는 전시 소품 (PRD 10-3)
  String? _photoPath;
  String? _category;
  DateTime? _deadline;
  DateTime? _pickupDate;
  final Set<int> _slots = {};
  bool _isLoading = false;
  final Map<SellField, String> _errors = {};
  String? _formError;

  /// 자재 등록만 성공하고 수거 슬롯이 실패했을 때 기억해 둔 자재 (PRD 10-9)
  MaterialItem? _created;

  SaleType get saleType => _saleType;
  bool get isTimesale => _saleType == SaleType.timesale;
  String? get photoPath => _photoPath;
  String? get category => _category;
  DateTime? get deadline => _deadline;
  DateTime? get pickupDate => _pickupDate;
  Set<int> get slots => Set.unmodifiable(_slots);
  bool get isLoading => _isLoading;
  String? errorOf(SellField field) => _errors[field];
  bool get hasErrors => _errors.isNotEmpty;

  /// 등록 버튼 위 오류 (서버 연결 실패 등)
  String? get formError => _formError;

  /// 화면 위에서 첫 번째로 틀린 칸
  SellField? get firstError =>
      SellField.values.where(_errors.containsKey).firstOrNull;

  /// 고른 것이 하나라도 있는지 (작성 중 나가기 확인, PRD 3-j)
  bool get hasSelection =>
      _photoPath != null ||
      _category != null ||
      _deadline != null ||
      _pickupDate != null ||
      _slots.isNotEmpty;

  DateTime get now => _now();

  DateTime get today {
    final now = _now();
    return DateTime(now.year, now.month, now.day);
  }

  void _change(void Function() update, [List<SellField> fields = const []]) {
    if (_isLoading) return; // 로딩 중에는 바꾸지 않는다
    update();
    fields.forEach(_errors.remove);
    notifyListeners();
  }

  /// 탭을 바꾸면 보이던 오류를 모두 지운다 (PRD 3-a)
  void selectSaleType(SaleType type) => _change(() {
    _saleType = type;
    _errors.clear();
    _formError = null;
  });

  void setPhoto(String path) =>
      _change(() => _photoPath = path, [SellField.photo]);

  void selectCategory(String category) =>
      _change(() => _category = category, [SellField.category]);

  void setDeadline(DateTime deadline) =>
      _change(() => _deadline = deadline, [SellField.deadline]);

  /// 수거 날짜를 바꾸면, 지난 시간이 된 칩은 풀린다 (PRD 3-e)
  void setPickupDate(DateTime date) => _change(() {
    _pickupDate = DateTime(date.year, date.month, date.day);
    _slots.removeWhere(isPastSlot);
  }, [SellField.pickupDate, SellField.slots]);

  void toggleSlot(int hour) => _change(() {
    if (!_slots.remove(hour)) _slots.add(hour);
  }, [SellField.slots]);

  /// 칸을 고치면 그 칸의 안내만 지운다
  void clearError(SellField field) {
    if (_errors.remove(field) != null) notifyListeners();
  }

  static DateTime _slotTime(DateTime date, int hour) =>
      DateTime(date.year, date.month, date.day, hour);

  /// 수거 날짜가 오늘이면 이미 시작한 시간은 고를 수 없다 (PRD 3-e)
  bool isPastSlot(int hour) {
    final date = _pickupDate;
    return date != null && !_slotTime(date, hour).isAfter(_now());
  }

  /// 등록 버튼. 칸 검사 → 자재 등록 → 수거 슬롯 등록.
  /// 성공하면 완료 화면에 보여 줄 결과, 실패하면 null (칸 아래·버튼 위에 안내).
  Future<SellResult?> submit(SellForm form) async {
    if (_isLoading) return null; // 두 번 요청 방지
    final now = _now();
    _errors
      ..clear()
      ..addAll(_validate(form, now));
    _formError = null;
    if (_errors.isNotEmpty) {
      notifyListeners();
      return null;
    }

    _isLoading = true;
    notifyListeners();
    try {
      // 자재가 이미 등록됐으면 수거 슬롯만 다시 보낸다 (PRD 10-9)
      final material = _created ??= await _service.registerMaterial(
        _request(form, now),
      );
      final slots = await _service.registerSlots(
        PickupSlotRequest(
          materialId: material.materialId,
          pickupTimes: [
            for (final hour in _slots.toList()..sort())
              _slotTime(_pickupDate!, hour),
          ],
        ),
      );
      _created = null;
      return (material: material, slots: slots);
    } on ApiException catch (e) {
      _showServerError(e);
      return null;
    } catch (_) {
      _formError = SellTexts.unknownError;
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 400 칸별 오류는 그 칸 아래, 나머지는 등록 버튼 위 (PRD 3-h)
  void _showServerError(ApiException e) {
    for (final MapEntry(:key, :value) in e.fieldErrors.entries) {
      final field = SellField.fromServer(key);
      if (field == null) {
        _formError ??= value.first; // sale_type, start_at 등
      } else {
        _errors[field] = value.first;
      }
    }
    if (e.fieldErrors.isEmpty) _formError = e.message;
  }

  MaterialRequest _request(SellForm form, DateTime now) {
    int price(String text) => SellFormat.parseInt(text)!;
    final name = form.name.trim();
    final quantity = int.parse(form.quantity);
    final weight = double.parse(form.weight);
    final location = form.location.trim();
    if (!isTimesale) {
      return MaterialRequest.fixed(
        name: name,
        category: _category!,
        quantity: quantity,
        weightKg: weight,
        originPrice: price(form.originPrice),
        price: price(form.price),
        pickupLocation: location,
        photoPath: _photoPath!,
      );
    }
    return MaterialRequest.timesale(
      name: name,
      category: _category!,
      quantity: quantity,
      weightKg: weight,
      originPrice: price(form.originPrice),
      timesale: TimesaleTerms(
        startPrice: price(form.startPrice),
        minPrice: price(form.minPrice),
        dropPerHour: price(form.drop),
        startAt: now, // 시작 시각은 등록 버튼을 누른 순간 (PRD 3-d)
        deadline: _deadline!,
      ),
      pickupLocation: location,
      photoPath: _photoPath!,
    );
  }

  /// 칸 검사 (PRD 3-h). 틀린 칸 → 안내 문구. 칸마다 첫 번째 안내만 남긴다.
  Map<SellField, String> _validate(SellForm form, DateTime now) {
    final errors = <SellField, String>{};
    void need(SellField field, bool ok, String message) {
      if (!ok) errors.putIfAbsent(field, () => message);
    }

    final quantity = SellFormat.parseInt(form.quantity);
    final weight = form.weight;
    need(SellField.photo, _photoPath != null, SellTexts.photoRequired);
    need(SellField.name, form.name.trim().isNotEmpty, SellTexts.nameRequired);
    need(SellField.category, _category != null, SellTexts.categoryRequired);
    need(SellField.quantity, quantity != null, SellTexts.quantityRequired);
    need(SellField.quantity, (quantity ?? 1) >= 1, SellTexts.quantityTooSmall);
    need(SellField.weight, weight.isNotEmpty, SellTexts.weightRequired);
    need(SellField.weight, _validWeight(weight), SellTexts.weightInvalid);
    if (!isTimesale) {
      need(SellField.price, form.price.isNotEmpty, SellTexts.priceRequired);
    }
    need(
      SellField.originPrice,
      form.originPrice.isNotEmpty,
      SellTexts.originPriceRequired,
    );
    if (isTimesale) _validateTimesale(form, now, need);
    need(
      SellField.location,
      form.location.trim().isNotEmpty,
      SellTexts.locationRequired,
    );

    final date = _pickupDate;
    need(SellField.pickupDate, date != null, SellTexts.pickupDateRequired);
    need(SellField.slots, _slots.isNotEmpty, SellTexts.slotRequired);
    if (date != null) {
      final allFuture = _slots.every((h) => _slotTime(date, h).isAfter(now));
      need(SellField.slots, allFuture, SellTexts.slotPast);
    }
    return errors;
  }

  /// 타임세일 칸: 마감 일시, 시작가·최저가·하락폭과 그 관계
  void _validateTimesale(
    SellForm form,
    DateTime now,
    void Function(SellField, bool, String) need,
  ) {
    final deadline = _deadline;
    need(SellField.deadline, deadline != null, SellTexts.deadlineRequired);
    need(
      SellField.deadline,
      deadline == null || deadline.isAfter(now),
      SellTexts.deadlinePast,
    );

    final start = SellFormat.parseInt(form.startPrice);
    final min = SellFormat.parseInt(form.minPrice);
    final drop = SellFormat.parseInt(form.drop);
    need(SellField.startPrice, start != null, SellTexts.startPriceRequired);
    need(SellField.minPrice, min != null, SellTexts.minPriceRequired);
    need(SellField.drop, drop != null, SellTexts.dropRequired);
    if (start == null || min == null || drop == null) return;
    need(SellField.minPrice, min <= start, SellTexts.minPriceTooHigh);
    need(SellField.drop, drop >= 1, SellTexts.dropTooSmall);
    if (min <= start) {
      need(SellField.drop, drop <= start - min, SellTexts.dropTooLarge);
    }
  }

  /// 0보다 크고 소수 둘째 자리까지 (비어 있으면 다른 안내가 먼저 나온다)
  static bool _validWeight(String text) {
    if (text.isEmpty) return true;
    final value = double.tryParse(text);
    return value != null &&
        value > 0 &&
        RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text);
  }
}

/// 판매 등록 화면에 보이는 숫자·날짜 모양. (PRD 4장 "공통")
/// 패키지 없이 직접 만든다.
class SellFormat {
  SellFormat._();

  static const List<String> _weekdays = ['월', '화', '수', '목', '금', '토', '일'];

  static String _two(int n) => n.toString().padLeft(2, '0');
  static String _weekday(DateTime d) => _weekdays[d.weekday - 1];

  /// 세 자리마다 쉼표: 160000 → "160,000"
  static String comma(int value) {
    final digits = value.abs().toString();
    final buffer = StringBuffer(value < 0 ? '-' : '');
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  /// 160000 → "160,000원", 없으면 "—"
  static String won(int? value) => value == null
      ? SellTexts.disabledValue
      : '${comma(value)}${SellTexts.unitWon}';

  /// "160,000" → 160000. 비었거나 숫자가 아니면 null
  static int? parseInt(String text) => int.tryParse(text.replaceAll(',', ''));

  /// 12.0 → "12", 12.5 → "12.5", 12.25 → "12.25"
  static String weight(double kg) {
    final text = kg.toStringAsFixed(2);
    return text.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  /// 수거 날짜 칸: "9월 30일 (수)"
  static String date(DateTime d) => '${d.month}월 ${d.day}일 (${_weekday(d)})';

  /// 완료 화면 수거 날짜: "2026년 9월 30일 (수)"
  static String fullDate(DateTime d) => '${d.year}년 ${date(d)}';

  /// 마감 일시: "2026.09.30 (수) · 18:00"
  static String dateTime(DateTime d) =>
      '${d.year}.${_two(d.month)}.${_two(d.day)} (${_weekday(d)}) · '
      '${_two(d.hour)}:${_two(d.minute)}';

  /// 수거 시간 칩: 14 → "14:00~15:00"
  static String slot(int hour) => '${_two(hour)}:00~${_two(hour + 1)}:00';
}

/// 가격 칸: 숫자만 받고 입력하는 대로 세 자리마다 쉼표를 붙인다. (PRD 10-8)
/// 글자 수 제한은 쉼표를 뺀 숫자 개수로 센다.
class CommaInputFormatter extends TextInputFormatter {
  const CommaInputFormatter({this.maxDigits = SellTexts.priceMaxDigits});

  final int maxDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > maxDigits) return oldValue;
    digits = digits.replaceFirst(RegExp(r'^0+(?=\d)'), ''); // 앞의 0 정리
    final text = digits.isEmpty ? '' : SellFormat.comma(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// 중량 칸: 숫자와 점 하나, 소수 둘째 자리까지 (PRD 10-22)
final TextInputFormatter weightInputFormatter =
    FilteringTextInputFormatter.allow(RegExp(r'^\d{0,6}(\.\d{0,2})?'));
