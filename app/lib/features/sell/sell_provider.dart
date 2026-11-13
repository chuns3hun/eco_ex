import 'package:flutter/services.dart';

import '../../models/sell_texts.dart';

// 판매 등록 화면 상태(SellProvider)와 칸 검사는 4단계에서 이 파일에 더한다. (PRD 10-28)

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
