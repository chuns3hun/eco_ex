/// 화면에 보이는 숫자·날짜 모양. 여러 화면이 같이 쓴다. (앱 홈 PRD 10-14)
/// 패키지 없이 직접 만든다.
class AppFormat {
  AppFormat._();

  static const String _won = '원';
  static const String _empty = '—';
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
  static String won(int? value) =>
      value == null ? _empty : '${comma(value)}$_won';

  /// "160,000" → 160000. 비었거나 숫자가 아니면 null
  static int? parseInt(String text) => int.tryParse(text.replaceAll(',', ''));

  /// 12.0 → "12", 12.5 → "12.5", 12.25 → "12.25"
  static String weight(double kg) {
    final text = kg.toStringAsFixed(2);
    return text.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  /// "9월 30일 (수)"
  static String date(DateTime d) => '${d.month}월 ${d.day}일 (${_weekday(d)})';

  /// "2026년 9월 30일 (수)"
  static String fullDate(DateTime d) => '${d.year}년 ${date(d)}';

  /// "2026.09.30 (수) · 18:00"
  static String dateTime(DateTime d) =>
      '${d.year}.${_two(d.month)}.${_two(d.day)} (${_weekday(d)}) · '
      '${_two(d.hour)}:${_two(d.minute)}';

  /// 수거 시간 칩: 14 → "14:00~15:00"
  static String slot(int hour) => '${_two(hour)}:00~${_two(hour + 1)}:00';
}
