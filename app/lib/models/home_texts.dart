import '../core/app_format.dart';
import 'material.dart';

/// 앱 홈에 보이는 글자와, 카드 글자를 만드는 함수. (구현 가이드라인 4장 2단계 2번, 앱 홈 PRD 3장·4장)
/// 문구를 바꿀 때는 이 파일만 고친다.
class HomeTexts {
  HomeTexts._();

  // ---------- 화면 글자 ----------

  static const String searchHint = '자재명 검색';
  static const String fixedTitle = '전시 자재';
  static const String fixedSubtitle = '고정가 자재';
  static const String timesaleTitle = '전시장 소품';
  static const String timesaleSubtitle = 'D-Day 타임세일';
  static const String categoryTitle = '자재 카테고리';
  static const String categoryMore = '전체보기';

  /// 검색창·카테고리·카드를 누르면 (자재 검색·상품 상세 프로그램 전까지)
  static const String comingSoon = '준비 중인 기능이에요';

  // 안내 (PRD 3-i)
  static const String emptyAll = '아직 판매 중인 자재가 없어요';
  static const String emptyFixed = '판매 중인 전시 자재가 없어요';
  static const String emptyTimesale = '진행 중인 타임세일이 없어요';
  static const String retryButton = '다시 시도';

  /// 예상하지 못한 오류
  static const String unknownError = '목록을 불러오지 못했어요. 잠시 후 다시 시도해 주세요.';

  // ---------- 카드 글자 (PRD 3-d) ----------

  static const String fixedBadge = '고정가';
  static const String endedBadge = '마감';
  static const String noGrade = '등급 분석 전';

  /// 정보 줄: "4개 · 48kg · A급", 등급이 없으면 "… · 등급 분석 전"
  static String info(MaterialItem item) {
    final grade = item.conditionGrade == null
        ? noGrade
        : '${item.conditionGrade}급';
    return '${item.quantity}개 · ${AppFormat.weight(item.weightKg)}kg · $grade';
  }

  /// 큰 가격: 정가는 판매가, 타임세일은 지금 가격
  static String price(MaterialItem item) => item.timesale == null
      ? AppFormat.won(item.price)
      : AppFormat.won(item.currentPrice);

  /// 취소선 가격. 보일 필요가 없으면 null (PRD 10-3, 10-4)
  /// - 정가: 원가가 판매가보다 클 때 원가
  /// - 타임세일: 시작가가 지금 가격보다 클 때 시작가
  static String? strikePrice(MaterialItem item) {
    final timesale = item.timesale;
    if (timesale == null) {
      final origin = item.originPrice;
      final price = item.price;
      if (origin != null && price != null && origin > price) {
        return AppFormat.won(origin);
      }
      return null;
    }
    final current = item.currentPrice;
    if (current != null && timesale.startPrice > current) {
      return AppFormat.won(timesale.startPrice);
    }
    return null;
  }

  /// 마감이 지났는지 (같은 시각이면 지난 것으로 본다)
  static bool isEnded(DateTime deadline, DateTime now) =>
      !deadline.isAfter(now);

  /// 남은 시간 (PRD 3-c)
  /// - 지났으면 "마감"
  /// - 24시간 미만이면 "00:45:12" (시:분:초)
  /// - 24시간 이상이면 "D-20" (마감 날짜 − 오늘 날짜)
  static String remaining(DateTime deadline, DateTime now) {
    if (isEnded(deadline, now)) return endedBadge;
    final left = deadline.difference(now);
    if (left < const Duration(hours: 24)) {
      String two(int n) => n.toString().padLeft(2, '0');
      final hours = left.inHours;
      final minutes = left.inMinutes % 60;
      final seconds = left.inSeconds % 60;
      return '${two(hours)}:${two(minutes)}:${two(seconds)}';
    }
    // 날짜만 비교한다 (시각은 뺀다)
    final deadlineDay = DateTime.utc(
      deadline.year,
      deadline.month,
      deadline.day,
    );
    final today = DateTime.utc(now.year, now.month, now.day);
    return 'D-${deadlineDay.difference(today).inDays}';
  }
}
