import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/api_client.dart';
import '../../features/auth/auth_provider.dart';
import '../../features/review/review_service.dart';
import '../../models/order_item.dart';
import '../../models/review_item.dart';
import '../../models/review_texts.dart';
import 'review_widgets.dart';

/// 판매자 후기 작성 바텀시트 모달. (docs/figma/review.png)
/// 주문 상태 화면에서 수거 완료 시 열린다.
class ReviewModal extends StatefulWidget {
  const ReviewModal({super.key, required this.order, this.service});

  final OrderItem order;

  /// 테스트 등에서 주입받을 ReviewService
  final ReviewService? service;

  /// 모달 바텀시트를 여는 정적 헬퍼 함수
  static Future<bool?> show(
    BuildContext context, {
    required OrderItem order,
    ReviewService? service,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ReviewModal(order: order, service: service),
    );
  }

  @override
  State<ReviewModal> createState() => _ReviewModalState();
}

class _ReviewModalState extends State<ReviewModal> {
  late final TextEditingController _contentController;
  int _rating = 5;
  int _charCount = 0;
  bool _isSubmitting = false;

  static const int _maxChars = 500;

  @override
  void initState() {
    super.initState();
    _contentController = TextEditingController();
    _contentController.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _contentController.removeListener(_onTextChanged);
    _contentController.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    setState(() {
      _charCount = _contentController.text.length;
    });
  }

  void _onRatingChanged(int newRating) {
    setState(() {
      _rating = newRating;
    });
  }

  Future<void> _submitReview() async {
    if (_isSubmitting) return;

    setState(() => _isSubmitting = true);

    try {
      final service = widget.service ?? ReviewService();
      final buyerName = context.read<AuthProvider>().name ?? '';
      await service.createReview(
        order: widget.order,
        request: ReviewCreateRequest(
          rating: _rating,
          content: _contentController.text,
        ),
        buyerName: buyerName,
      );

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(ReviewTexts.reviewSubmitted),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), behavior: SnackBarBehavior.floating),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(ApiClient.connectionError),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. 드래그 핸들 바
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // 2. 헤더: 제목 + 닫기(X)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  ReviewTexts.reviewModalTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  splashRadius: 20,
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 3. 주문 자재 요약 카드 (전달받은 OrderItem에서 직접 추출)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppTheme.radius),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.order.sellerName,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.order.materialName,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 4. 별점 선택 영역
            Center(
              child: Column(
                children: [
                  Text(
                    ReviewTexts.transactionQuestion,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  RatingStarsWidget(
                    rating: _rating,
                    onChanged: _onRatingChanged,
                    starSize: 38,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    ReviewTexts.ratingDescription(_rating),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 5. 후기 내용 입력 영역
            Text(
              ReviewTexts.reviewContentLabel,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _contentController,
              maxLines: 5,
              maxLength: _maxChars,
              decoration: InputDecoration(
                hintText: ReviewTexts.reviewContentHint,
                counterText: ReviewTexts.charCount(_charCount, _maxChars),
                counterStyle: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // 6. 하단 등록 버튼
            FilledButton(
              onPressed: _isSubmitting ? null : _submitReview,
              child: _isSubmitting
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: colorScheme.onPrimary,
                      ),
                    )
                  : const Text(ReviewTexts.submitReviewButton),
            ),
          ],
        ),
      ),
    );
  }
}
