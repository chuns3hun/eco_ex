import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../core/api_client.dart';
import '../../core/app_format.dart';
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

  /// 서버 칸 이름 → 화면 칸. 모르는 칸이면 null (회원가입 SignupField와 같은 모양)
  static SellField? fromServer(String name) {
    for (final field in values) {
      if (field.serverName == name) return field;
    }
    return null;
  }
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
  SellField? get firstError {
    for (final field in SellField.values) {
      if (_errors.containsKey(field)) return field;
    }
    return null;
  }

  /// 고른 것이 하나라도 있는지 (작성 중 나가기 확인, PRD 3-j)
  bool get hasSelection =>
      _photoPath != null ||
      _category != null ||
      _deadline != null ||
      _pickupDate != null ||
      _slots.isNotEmpty;

  DateTime get today {
    final now = _now();
    return DateTime(now.year, now.month, now.day);
  }

  // 고르는 값 바꾸기: 로딩 중에는 바꾸지 않고, 그 칸의 안내를 지운다.

  /// 탭을 바꾸면 보이던 오류를 모두 지운다 (PRD 3-a)
  void selectSaleType(SaleType type) {
    if (_isLoading) return;
    _saleType = type;
    _errors.clear();
    _formError = null;
    notifyListeners();
  }

  void setPhoto(String path) {
    if (_isLoading) return;
    _photoPath = path;
    _errors.remove(SellField.photo);
    notifyListeners();
  }

  void selectCategory(String category) {
    if (_isLoading) return;
    _category = category;
    _errors.remove(SellField.category);
    notifyListeners();
  }

  void setDeadline(DateTime deadline) {
    if (_isLoading) return;
    _deadline = deadline;
    _errors.remove(SellField.deadline);
    notifyListeners();
  }

  /// 수거 날짜를 바꾸면, 지난 시간이 된 칩은 풀린다 (PRD 3-e)
  void setPickupDate(DateTime date) {
    if (_isLoading) return;
    _pickupDate = DateTime(date.year, date.month, date.day);
    _slots.removeWhere((hour) => isPastSlot(hour));
    _errors.remove(SellField.pickupDate);
    _errors.remove(SellField.slots);
    notifyListeners();
  }

  /// 시간 칩: 고른 칩이면 풀고, 아니면 고른다
  void toggleSlot(int hour) {
    if (_isLoading) return;
    if (_slots.contains(hour)) {
      _slots.remove(hour);
    } else {
      _slots.add(hour);
    }
    _errors.remove(SellField.slots);
    notifyListeners();
  }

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
    for (final entry in e.fieldErrors.entries) {
      final field = SellField.fromServer(entry.key);
      final message = entry.value.first;
      if (field == null) {
        _formError ??= message; // sale_type, start_at 등은 버튼 위
      } else {
        _errors[field] = message;
      }
    }
    if (e.fieldErrors.isEmpty) _formError = e.message;
  }

  MaterialRequest _request(SellForm form, DateTime now) {
    int price(String text) => AppFormat.parseInt(text)!;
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

  /// 칸 검사 (PRD 3-h). 틀린 칸 → 안내 문구. 화면 위에서부터 차례로 본다.
  Map<SellField, String> _validate(SellForm form, DateTime now) {
    final errors = <SellField, String>{};

    if (_photoPath == null) {
      errors[SellField.photo] = SellTexts.photoRequired;
    }
    if (form.name.trim().isEmpty) {
      errors[SellField.name] = SellTexts.nameRequired;
    }
    if (_category == null) {
      errors[SellField.category] = SellTexts.categoryRequired;
    }

    final quantity = AppFormat.parseInt(form.quantity);
    if (quantity == null) {
      errors[SellField.quantity] = SellTexts.quantityRequired;
    } else if (quantity < 1) {
      errors[SellField.quantity] = SellTexts.quantityTooSmall;
    }

    if (form.weight.isEmpty) {
      errors[SellField.weight] = SellTexts.weightRequired;
    } else if (!_validWeight(form.weight)) {
      errors[SellField.weight] = SellTexts.weightInvalid;
    }

    // 정가(전시 자재)만 판매가를 본다
    if (!isTimesale && form.price.isEmpty) {
      errors[SellField.price] = SellTexts.priceRequired;
    }
    if (form.originPrice.isEmpty) {
      errors[SellField.originPrice] = SellTexts.originPriceRequired;
    }

    // 타임세일(전시 소품)만 마감 일시와 가격 조건을 본다
    if (isTimesale) {
      final deadline = _deadline;
      if (deadline == null) {
        errors[SellField.deadline] = SellTexts.deadlineRequired;
      } else if (!deadline.isAfter(now)) {
        errors[SellField.deadline] = SellTexts.deadlinePast;
      }

      final start = AppFormat.parseInt(form.startPrice);
      final min = AppFormat.parseInt(form.minPrice);
      final drop = AppFormat.parseInt(form.drop);
      if (start == null) {
        errors[SellField.startPrice] = SellTexts.startPriceRequired;
      }
      if (min == null) {
        errors[SellField.minPrice] = SellTexts.minPriceRequired;
      }
      if (drop == null) {
        errors[SellField.drop] = SellTexts.dropRequired;
      }
      // 세 칸이 모두 있을 때만 서로 비교한다
      if (start != null && min != null && drop != null) {
        if (min > start) {
          errors[SellField.minPrice] = SellTexts.minPriceTooHigh;
        }
        if (drop < 1) {
          errors[SellField.drop] = SellTexts.dropTooSmall;
        } else if (min <= start && drop > start - min) {
          errors[SellField.drop] = SellTexts.dropTooLarge;
        }
      }
    }

    if (form.location.trim().isEmpty) {
      errors[SellField.location] = SellTexts.locationRequired;
    }
    final date = _pickupDate;
    if (date == null) {
      errors[SellField.pickupDate] = SellTexts.pickupDateRequired;
    }
    if (_slots.isEmpty) {
      errors[SellField.slots] = SellTexts.slotRequired;
    } else if (date != null &&
        _slots.any((hour) => !_slotTime(date, hour).isAfter(now))) {
      errors[SellField.slots] = SellTexts.slotPast;
    }
    return errors;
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
    final text = digits.isEmpty ? '' : AppFormat.comma(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// 중량 칸: 숫자와 점 하나, 소수 둘째 자리까지 (PRD 10-22)
final TextInputFormatter weightInputFormatter =
    FilteringTextInputFormatter.allow(RegExp(r'^\d{0,6}(\.\d{0,2})?'));
