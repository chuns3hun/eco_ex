import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../models/review_texts.dart';
import 'review_modal.dart';
import 'review_widgets.dart';
import 'seller_materials_screen.dart';

/// 판매자 프로필 화면. (docs/figma/seller_profile.png)
/// 상품 상세, 주문 상세 등에서 판매자 상호명을 누르면 열린다.
class SellerProfileScreen extends StatefulWidget {
  const SellerProfileScreen({
    super.key,
    this.companyId = 1,
    this.companyName = '그린스테이지',
  });

  final int companyId;
  final String companyName;

  @override
  State<SellerProfileScreen> createState() => _SellerProfileScreenState();
}

class _SellerProfileScreenState extends State<SellerProfileScreen> {
  // 3단계 예시 데이터 (4단계에서 ReviewProvider 연동)
  late String _companyName;
  late String _industry;
  late int _salesCount;
  late int _reviewCount;
  late double? _ratingAverage;
  late int _sellingCount;
  late List<_DummyReview> _reviews;

  @override
  void initState() {
    super.initState();
    _loadSampleData();
  }

  void _loadSampleData() {
    _companyName = widget.companyName;
    _industry = '공간 · 인테리어 전시';
    _salesCount = 128;
    _reviewCount = 24;
    _ratingAverage = 4.8;
    _sellingCount = 18;

    _reviews = [
      const _DummyReview(
        buyerName: '김민지',
        createdAt: '2026.09.28',
        rating: 5,
        content:
            '사진과 상태가 같고 수거 시간도 정확했어요. 포장까지 도와주셔서 다음 전시에도 거래하고 싶어요.',
        materialName: '화이트 라운지 체어 · 4개 세트',
      ),
      const _DummyReview(
        buyerName: '스튜디오 온',
        createdAt: '2026.09.25',
        rating: 5,
        content:
            '트러스 상태가 정말 좋았어요. 연결 부품도 빠짐없이 챙겨 주셔서 현장 설치가 수월했습니다.',
        materialName: '알루미늄 트러스 300각 · 3m',
      ),
      const _DummyReview(
        buyerName: '박준호',
        createdAt: '2026.09.22',
        rating: 4,
        content:
            '문의에 빠르게 답해 주셨고 자재도 설명대로였어요. 수거 위치 안내가 특히 도움이 됐습니다.',
        materialName: 'MDF 합판 패널 · 18T',
      ),
    ];
  }

  Future<void> _onRefresh() async {
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    setState(() => _loadSampleData());
  }

  void _openReviewModal() async {
    final result = await ReviewModal.show(
      context,
      orderId: 142,
      companyName: _companyName,
      materialName: '화이트 라운지 체어 · 4개 세트',
    );
    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(ReviewTexts.reviewSubmitted),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _openSellerMaterials() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SellerMaterialsScreen(
          companyId: widget.companyId,
          companyName: _companyName,
          sellingCount: _sellingCount,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(ReviewTexts.sellerProfileTitle),
        actions: [
          // 에뮬레이터에서 후기 작성 모달을 바로 띄워볼 수 있는 테스트 버튼
          IconButton(
            icon: const Icon(Icons.rate_review_outlined),
            tooltip: '후기 작성 모달 테스트',
            onPressed: _openReviewModal,
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                ReviewTexts.logoText,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: AppTheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. 판매자 프로필 카드
              SellerProfileCard(
                companyName: _companyName,
                industry: _industry,
                salesCount: _salesCount,
                reviewCount: _reviewCount,
                ratingAverage: _ratingAverage,
              ),
              const SizedBox(height: 24),

              // 2. 후기 섹션 제목 + 정렬
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    ReviewTexts.reviewSectionHeader(_reviewCount),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Row(
                    children: [
                      Text(
                        ReviewTexts.sortLatest,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Icon(
                        Icons.keyboard_arrow_down,
                        size: 18,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 3. 후기 카드 목록
              if (_reviews.isEmpty)
                const EmptyReviewsWidget()
              else
                ..._reviews.map(
                  (review) => ReviewCard(
                    buyerName: review.buyerName,
                    createdAt: review.createdAt,
                    rating: review.rating,
                    content: review.content,
                    materialName: review.materialName,
                  ),
                ),

              const SizedBox(height: 8),

              // 4. 하단 유의 문구
              Center(
                child: Text(
                  ReviewTexts.reviewNotice,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
      // 5. 하단 고정 버튼: "판매 상품 N개 보기"
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: FilledButton(
            onPressed: _openSellerMaterials,
            child: Text(ReviewTexts.viewSellerMaterialsButton(_sellingCount)),
          ),
        ),
      ),
    );
  }
}

/// 3단계 레이아웃용 예시 후기 데이터
class _DummyReview {
  const _DummyReview({
    required this.buyerName,
    required this.createdAt,
    required this.rating,
    required this.content,
    required this.materialName,
  });

  final String buyerName;
  final String createdAt;
  final int rating;
  final String content;
  final String materialName;
}
