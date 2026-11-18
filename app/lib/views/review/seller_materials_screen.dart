import 'package:flutter/material.dart';

import '../../core/app_format.dart';
import '../../core/app_theme.dart';
import '../../models/review_texts.dart';

/// 판매자가 판매 중인 자재 목록 화면. (PRD 3-d)
/// 판매자 프로필 화면의 "판매 상품 N개 보기" 버튼에서 연결된다.
class SellerMaterialsScreen extends StatelessWidget {
  const SellerMaterialsScreen({
    super.key,
    required this.companyId,
    required this.companyName,
    this.sellingCount = 2,
  });

  final int companyId;
  final String companyName;
  final int sellingCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // 3단계 레이아웃용 예시 자재 목록 (4단계에서 실제/더미 API 연동)
    final sampleMaterials = [
      const _SampleMaterial(
        materialId: 7,
        name: '화이트 라운지 체어 · 4개 세트',
        category: '가구',
        conditionGrade: 'A',
        saleType: 'TIMESALE',
        price: 85000,
        quantity: 4,
        pickupLocation: 'KINTEX 제1전시장 4홀',
      ),
      const _SampleMaterial(
        materialId: 8,
        name: '알루미늄 트러스 300각 · 3m',
        category: '금속',
        conditionGrade: 'A',
        saleType: 'FIXED',
        price: 726000,
        quantity: 12,
        pickupLocation: 'KINTEX 제1전시장 3홀',
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(ReviewTexts.sellerMaterialsTitle(companyName)),
      ),
      body: sampleMaterials.isEmpty
          ? Center(
              child: Text(
                ReviewTexts.emptyMaterials,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: sampleMaterials.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = sampleMaterials[index];
                return _MaterialCard(item: item);
              },
            ),
    );
  }
}

class _MaterialCard extends StatelessWidget {
  const _MaterialCard({required this.item});

  final _SampleMaterial item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 자재 이미지 플레이스홀더
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppTheme.radius),
              border: Border.all(color: colorScheme.outlineVariant),
            ),
            child: Icon(
              Icons.inventory_2_outlined,
              color: colorScheme.onSurfaceVariant,
              size: 32,
            ),
          ),
          const SizedBox(width: 14),
          // 자재 정보
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // 카테고리 칩
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        item.category,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 10,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    // 등급 칩
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${item.conditionGrade}급',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                    const Spacer(),
                    // 판매 방식
                    Text(
                      item.saleType == 'TIMESALE' ? '타임세일' : '정가',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: item.saleType == 'TIMESALE'
                            ? Colors.deepOrange
                            : colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                // 규칙 2: 수량은 '${item.quantity}개'로 표기
                Text(
                  '${AppFormat.won(item.price)} · 수량 ${item.quantity}개',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.pickupLocation,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SampleMaterial {
  const _SampleMaterial({
    required this.materialId,
    required this.name,
    required this.category,
    required this.conditionGrade,
    required this.saleType,
    required this.price,
    required this.quantity,
    required this.pickupLocation,
  });

  final int materialId;
  final String name;
  final String category;
  final String conditionGrade;
  final String saleType;
  final int price;
  final int quantity;
  final String pickupLocation;
}
