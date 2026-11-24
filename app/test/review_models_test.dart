import 'package:app/models/review_item.dart';
import 'package:app/models/review_texts.dart';
import 'package:flutter_test/flutter_test.dart';

/// 후기 모델(ReviewItem, ReviewCreateRequest) 및 한국어 서식(ReviewTexts) 테스트
void main() {
  Map<String, dynamic> sampleReviewJson() => {
    'review_id': 55,
    'order_id': 142,
    'rating': 5,
    'content': '사진과 상태가 같고 수거 시간도 정확했어요.',
    'created_at': '2026-09-30T16:02:00+09:00',
    'material_name': '알루미늄 트러스 300각',
    'seller': {'company_id': 1, 'company_name': '그린스테이지'},
    'buyer_name': '김민지',
  };

  group('ReviewItem', () {
    test('API 명세(#16, #19)의 후기 응답 JSON을 정상 파싱한다', () {
      final json = sampleReviewJson();
      final item = ReviewItem.fromJson(json);

      expect(item.reviewId, 55);
      expect(item.orderId, 142);
      expect(item.rating, 5);
      expect(item.content, '사진과 상태가 같고 수거 시간도 정확했어요.');
      expect(item.materialName, '알루미늄 트러스 300각');
      expect(item.sellerCompanyId, 1);
      expect(item.sellerCompanyName, '그린스테이지');
      expect(item.buyerName, '김민지');
      expect(
        item.createdAt,
        DateTime.parse('2026-09-30T16:02:00+09:00').toLocal(),
      );
      expect(item.createdAtFormatted, '2026.09.30');
    });

    test('toJson()을 호출하면 API 명세와 일치하는 Map을 반환한다', () {
      final json = sampleReviewJson();
      final item = ReviewItem.fromJson(json);
      final serialized = item.toJson();

      expect(serialized['review_id'], 55);
      expect(serialized['order_id'], 142);
      expect(serialized['rating'], 5);
      expect(serialized['content'], '사진과 상태가 같고 수거 시간도 정확했어요.');
      expect(serialized['material_name'], '알루미늄 트러스 300각');
      expect(serialized['buyer_name'], '김민지');
      expect(serialized['seller'], {'company_id': 1, 'company_name': '그린스테이지'});
    });

    test('content가 null이거나 비어있어도 빈 문자열로 안전하게 처리한다', () {
      final json = sampleReviewJson();
      json['content'] = null;

      final item = ReviewItem.fromJson(json);
      expect(item.content, '');
    });

    test('JSON 객체가 아니거나 필수 필드가 없으면 FormatException을 던진다', () {
      expect(
        () => ReviewItem.fromJson('invalid'),
        throwsA(isA<FormatException>()),
      );

      final noReviewId = sampleReviewJson()..remove('review_id');
      expect(
        () => ReviewItem.fromJson(noReviewId),
        throwsA(isA<FormatException>()),
      );

      final noSeller = sampleReviewJson()..remove('seller');
      expect(
        () => ReviewItem.fromJson(noSeller),
        throwsA(isA<FormatException>()),
      );

      final badDate = sampleReviewJson()..['created_at'] = 'invalid_date';
      expect(
        () => ReviewItem.fromJson(badDate),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('ReviewCreateRequest', () {
    test('후기 등록 요청을 올바른 JSON으로 변환한다', () {
      const request = ReviewCreateRequest(rating: 5, content: '수거 위치가 정확했습니다.');

      final json = request.toJson();
      expect(json['rating'], 5);
      expect(json['content'], '수거 위치가 정확했습니다.');
    });

    test('내용 없이 별점만으로도 요청을 생성할 수 있다', () {
      const request = ReviewCreateRequest(rating: 4);

      final json = request.toJson();
      expect(json['rating'], 4);
      expect(json['content'], '');
      expect(request.validate(), isNull);
    });

    test('별점이 1~5 범위를 벗어나면 유효성 검사에서 오류 메시지를 반환한다', () {
      const tooLow = ReviewCreateRequest(rating: 0);
      expect(tooLow.validate(), '1에서 5 사이로 입력해 주세요.');

      const tooHigh = ReviewCreateRequest(rating: 6);
      expect(tooHigh.validate(), '1에서 5 사이로 입력해 주세요.');
    });

    test('내용이 500자를 초과하면 유효성 검사에서 오류 메시지를 반환한다', () {
      final longContent = '가' * 501;
      final request = ReviewCreateRequest(rating: 5, content: longContent);

      expect(request.validate(), '500자 이하로 입력해 주세요.');
    });
  });

  group('ReviewTexts 서식 및 규칙 검증', () {
    test('수량은 \'\${quantity}개\' 형식으로 표시된다 (AppFormat.pieces 사용 안 함)', () {
      expect(ReviewTexts.pieces(4), '4개');
      expect(ReviewTexts.pieces(12), '12개');
    });

    test('글자 수 카운터가 올바르게 포맷된다', () {
      expect(ReviewTexts.charCount(52, 500), '52 / 500자');
      expect(ReviewTexts.charCount(0, 500), '0 / 500자');
    });

    test('누적 판매 및 평점 서식이 올바르게 포맷된다', () {
      expect(ReviewTexts.salesCount(128), '128건');
      expect(ReviewTexts.ratingScore(4.8), '4.8 / 5.0');
      expect(ReviewTexts.viewSellerMaterialsButton(18), '판매 상품 18개 보기');
    });

    test('별점 점수에 따른 설명 문구가 정확하게 매칭된다', () {
      expect(ReviewTexts.ratingDescription(5), '5점 · 아주 만족해요');
      expect(ReviewTexts.ratingDescription(4), '4점 · 만족해요');
      expect(ReviewTexts.ratingDescription(3), '3점 · 보통이에요');
      expect(ReviewTexts.ratingDescription(2), '2점 · 아쉬워요');
      expect(ReviewTexts.ratingDescription(1), '1점 · 별로예요');
      expect(ReviewTexts.ratingDescription(0), '');
    });
  });
}
