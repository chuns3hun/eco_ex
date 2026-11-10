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

  /// 테스트에서만 "지금"을 정해진 시각으로 바꿀 때 쓴다. (앱에서는 항상 null)
  static DateTime Function()? nowForTest;

  /// 지금 한국 시각 (시간대 정보 없는 벽시계 값)
  static DateTime nowKst() {
    if (nowForTest != null) return nowForTest!();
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

  /// 타임세일 남은 시간 (홈 카드의 빨간 칩)
  /// - 마감이 지났으면 "마감"
  /// - 24시간 미만: "00:45:12" (시:분:초)
  /// - 24시간 이상: "D-20" (남은 날 수, 하루 미만은 버림)
  static String remaining(DateTime deadlineKst, DateTime nowKst) {
    final left = deadlineKst.difference(nowKst);
    if (left <= Duration.zero) return '마감';
    if (left < const Duration(hours: 24)) {
      final h = left.inHours;
      final m = left.inMinutes % 60;
      final s = left.inSeconds % 60;
      return '${_two(h)}:${_two(m)}:${_two(s)}';
    }
    return 'D-${left.inDays}';
  }

  /// 카드에 취소선으로 보여 줄 가격. 없으면 null.
  /// 1) 원가(origin_price)가 있고 지금 가격보다 비싸면 → 원가
  /// 2) 타임세일이고 지금 가격이 시작가보다 내려갔으면 → 시작가
  /// 3) 그 밖에는 취소선 없음
  static int? strikePrice({
    required int? originPrice,
    required int? currentPrice,
    int? startPrice, // 타임세일일 때만
  }) {
    if (currentPrice == null) return null;
    if (originPrice != null && originPrice > currentPrice) return originPrice;
    if (startPrice != null && startPrice > currentPrice) return startPrice;
    return null;
  }

  /// 서버의 무게 글자에서 쓸데없는 0을 뺀다. "84.50" → "84.5", "5.00" → "5"
  static String weightKg(String value) {
    if (!value.contains('.')) return value;
    final trimmed = value.replaceFirst(RegExp(r'0+$'), '');
    return trimmed.endsWith('.')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  /// 상태 등급: null이면 "등급 분석 전", 있으면 "A급"
  static String gradeLabel(String? grade) =>
      grade == null ? '등급 분석 전' : '$grade급';
}
