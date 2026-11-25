import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/app_theme.dart';
import '../../features/review/review_service.dart';
import '../../models/common_texts.dart';
import '../../models/material.dart';
import '../../models/review_texts.dart';
import '../detail/material_detail_screen.dart';
import '../home/home_widgets.dart';

/// 판매자가 판매 중인 자재 목록 화면. (PRD 3-d)
/// 판매자 프로필 화면의 "판매 상품 N개 보기" 버튼에서 연결된다.
/// 홈 화면과 동일한 HomeMaterialCard를 재사용한다.
class SellerMaterialsScreen extends StatefulWidget {
  const SellerMaterialsScreen({
    super.key,
    required this.companyId,
    required this.companyName,
    this.sellingCount = 0,
    this.service,
  });

  final int companyId;
  final String companyName;
  final int sellingCount;
  final ReviewService? service;

  @override
  State<SellerMaterialsScreen> createState() => _SellerMaterialsScreenState();
}

class _SellerMaterialsScreenState extends State<SellerMaterialsScreen> {
  late final ReviewService _service;
  List<MaterialItem> _materials = const [];
  bool _isLoading = true;
  String? _errorMessage;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? ReviewService();
    _loadMaterials();

    // 타임세일 실시간 시간 갱신용 1초 타이머
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadMaterials() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await _service.getSellerMaterials(widget.companyId);
      if (!mounted) return;
      setState(() {
        _materials = list;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e is ApiException ? e.message : e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final now = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(ReviewTexts.sellerMaterialsTitle(widget.companyName)),
      ),
      body: _buildBody(theme, colorScheme, now),
    );
  }

  Widget _buildBody(ThemeData theme, ColorScheme colorScheme, DateTime now) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primary),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _errorMessage!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _loadMaterials,
              child: const Text(CommonTexts.retry),
            ),
          ],
        ),
      );
    }

    if (_materials.isEmpty) {
      return Center(
        child: Text(
          ReviewTexts.emptyMaterials,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    // 홈 화면과 동일한 2열 HomeMaterialCard 그리드 재사용
    return RefreshIndicator(
      color: AppTheme.primary,
      onRefresh: _loadMaterials,
      child: GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 16,
          childAspectRatio: 0.65,
        ),
        itemCount: _materials.length,
        itemBuilder: (context, index) {
          final item = _materials[index];
          return HomeMaterialCard(
            item: item,
            now: now,
            // 카드를 누르면 상품 상세로 간다
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    MaterialDetailScreen(materialId: item.materialId),
              ),
            ),
          );
        },
      ),
    );
  }
}
