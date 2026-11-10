/// 화면·서버용 글자 만들기 (금액, 날짜)
///
/// 시간은 모두 "한국 시간(KST, +09:00) 벽시계"로 다룬다.
/// 에뮬레이터 시간대가 UTC여도, 사용자가 고른 "18:00"은 한국 시간 18:00으로 보낸다.
class Formatters {
  /// 726000 → "726,000원"
  static String won(int value) {
    final digits = value.abs().toString();
    final buffer = StringBuffer(value < 0 ? '-' : '');
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
    }
    return '$buffer원';
  }

  static const _weekdays = ['월', '화', '수', '목', '금', '토', '일'];

  static String _two(int n) => n.toString().padLeft(2, '0');

  /// 지금 한국 시각 (시간대 정보 없는 벽시계 값)
  static DateTime nowKst() {
    final u = DateTime.now().toUtc().add(const Duration(hours: 9));
    return DateTime(u.year, u.month, u.day, u.hour, u.minute, u.second);
  }

  /// 서버 시각 문자열 → 한국 시각 벽시계 값
  /// "2026-11-12T18:00:00+09:00" → DateTime(2026, 11, 12, 18, 0)
  static DateTime fromServer(String iso) {
    final u = DateTime.parse(iso).toUtc().add(const Duration(hours: 9));
    return DateTime(u.year, u.month, u.day, u.hour, u.minute, u.second);
  }

  /// 한국 시각 벽시계 값 → 서버로 보낼 문자열 "2026-11-12T18:00:00+09:00"
  static String toServer(DateTime kst) =>
      '${kst.year}-${_two(kst.month)}-${_two(kst.day)}'
      'T${_two(kst.hour)}:${_two(kst.minute)}:${_two(kst.second)}+09:00';

  /// "2026.11.12 (목)"
  static String date(DateTime kst) =>
      '${kst.year}.${_two(kst.month)}.${_two(kst.day)} (${_weekdays[kst.weekday - 1]})';

  /// "2026.11.12 (목) 18:00"
  static String dateTime(DateTime kst) =>
      '${date(kst)} ${_two(kst.hour)}:${_two(kst.minute)}';

  /// "2026년 11월 12일"
  static String koreanDate(DateTime kst) =>
      '${kst.year}년 ${kst.month}월 ${kst.day}일';

  /// 14 → "14:00~15:00" (1시간 수거 슬롯)
  static String hourSlot(int hour) => '${_two(hour)}:00~${_two(hour + 1)}:00';
}
