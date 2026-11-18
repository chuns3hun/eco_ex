import 'package:flutter/material.dart';

import '../../core/app_format.dart';
import '../../core/app_theme.dart';
import '../../models/search_texts.dart';

/// 상단 검색바 (뒤로가기 + 둥근 검색창 + 돋보기 + 지우기 X)
class SearchInputField extends StatelessWidget {
  const SearchInputField({
    super.key,
    required this.controller,
    required this.onSubmitted,
    required this.onClear,
    this.onChanged,
    this.hintText = SearchTexts.hint,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;
  final ValueChanged<String>? onChanged;
  final String hintText;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
          splashRadius: 22,
        ),
        Expanded(
          child: Container(
            height: 46,
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppTheme.radius),
              border: Border.all(color: AppTheme.primary, width: 1.5),
            ),
            child: TextField(
              controller: controller,
              autofocus: autofocus,
              textInputAction: TextInputAction.search,
              onSubmitted: onSubmitted,
              onChanged: onChanged,
              style: theme.textTheme.bodyMedium,
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                prefixIcon: const Icon(
                  Icons.search,
                  color: AppTheme.primary,
                  size: 22,
                ),
                hintText: hintText,
                hintStyle: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                suffixIcon: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller,
                  builder: (context, value, _) {
                    if (value.text.isEmpty) return const SizedBox.shrink();
                    return IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: onClear,
                      color: colorScheme.onSurfaceVariant,
                      splashRadius: 16,
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}

/// 가로 카테고리 칩 선택 바
class CategoryChipBar extends StatelessWidget {
  const CategoryChipBar({
    super.key,
    required this.categories,
    required this.selectedCategory,
    required this.onSelected,
  });

  final List<String> categories;
  final String selectedCategory;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final cat = categories[index];
          final isSelected = cat == selectedCategory;

          return GestureDetector(
            onTap: () => onSelected(cat),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.primary
                    : colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? AppTheme.primary
                      : colorScheme.outlineVariant,
                ),
              ),
              child: Center(
                child: Text(
                  cat,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected
                        ? Colors.white
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 상태 등급 및 가격 범위 상세 필터 바
class DetailFilterBar extends StatelessWidget {
  const DetailFilterBar({
    super.key,
    required this.grades,
    required this.selectedGrade,
    required this.onGradeSelected,
    required this.minPrice,
    required this.maxPrice,
    required this.onTapPriceFilter,
  });

  final List<String> grades;
  final String selectedGrade;
  final ValueChanged<String> onGradeSelected;
  final int? minPrice;
  final int? maxPrice;
  final VoidCallback onTapPriceFilter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasPriceFilter = minPrice != null || maxPrice != null;

    final priceLabel = hasPriceFilter
        ? '${minPrice != null ? AppFormat.won(minPrice!) : '0${SearchTexts.priceWon}'} ~ ${maxPrice != null ? AppFormat.won(maxPrice!) : SearchTexts.unlimited}'
        : SearchTexts.priceFilterDefault;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          // 가격 필터 칩 버튼
          ActionChip(
            avatar: Icon(
              Icons.tune_rounded,
              size: 16,
              color: hasPriceFilter ? Colors.white : AppTheme.primary,
            ),
            label: Text(priceLabel),
            labelStyle: theme.textTheme.bodySmall?.copyWith(
              color: hasPriceFilter
                  ? Colors.white
                  : colorScheme.onSurfaceVariant,
              fontWeight: hasPriceFilter ? FontWeight.bold : FontWeight.normal,
            ),
            backgroundColor: hasPriceFilter
                ? AppTheme.primary
                : colorScheme.surfaceContainerLowest,
            side: BorderSide(
              color: hasPriceFilter
                  ? AppTheme.primary
                  : colorScheme.outlineVariant,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            onPressed: onTapPriceFilter,
          ),
          const SizedBox(width: 8),

          // 상태 등급 칩들 (전체, A등급, B등급, C등급)
          for (final grade in grades) ...[
            GestureDetector(
              onTap: () => onGradeSelected(grade),
              child: Container(
                margin: const EdgeInsets.only(right: 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: selectedGrade == grade
                      ? AppTheme.primary.withValues(alpha: 0.12)
                      : colorScheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: selectedGrade == grade
                        ? AppTheme.primary
                        : colorScheme.outlineVariant,
                  ),
                ),
                child: Text(
                  grade,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: selectedGrade == grade
                        ? AppTheme.primary
                        : colorScheme.onSurfaceVariant,
                    fontWeight: selectedGrade == grade
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 가격 범위 설정 바텀시트
class PriceRangeBottomSheet extends StatefulWidget {
  const PriceRangeBottomSheet({
    super.key,
    this.initialMinPrice,
    this.initialMaxPrice,
    required this.onApply,
    required this.onReset,
  });

  final int? initialMinPrice;
  final int? initialMaxPrice;
  final void Function(int? min, int? max) onApply;
  final VoidCallback onReset;

  static Future<void> show(
    BuildContext context, {
    int? initialMinPrice,
    int? initialMaxPrice,
    required void Function(int? min, int? max) onApply,
    required VoidCallback onReset,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => PriceRangeBottomSheet(
        initialMinPrice: initialMinPrice,
        initialMaxPrice: initialMaxPrice,
        onApply: onApply,
        onReset: onReset,
      ),
    );
  }

  @override
  State<PriceRangeBottomSheet> createState() => _PriceRangeBottomSheetState();
}

class _PriceRangeBottomSheetState extends State<PriceRangeBottomSheet> {
  late final TextEditingController _minController;
  late final TextEditingController _maxController;

  @override
  void initState() {
    super.initState();
    _minController = TextEditingController(
      text: widget.initialMinPrice?.toString() ?? '',
    );
    _maxController = TextEditingController(
      text: widget.initialMaxPrice?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _minController.dispose();
    _maxController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                SearchTexts.priceFilterTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () {
                  widget.onReset();
                  Navigator.of(context).pop();
                },
                child: const Text(SearchTexts.reset),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _minController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: SearchTexts.minPriceLabel,
                    suffixText: SearchTexts.priceWon,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text('~'),
              ),
              Expanded(
                child: TextField(
                  controller: _maxController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: SearchTexts.maxPriceLabel,
                    suffixText: SearchTexts.priceWon,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              final min = int.tryParse(_minController.text.trim());
              final max = int.tryParse(_maxController.text.trim());
              widget.onApply(min, max);
              Navigator.of(context).pop();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.radius),
              ),
            ),
            child: const Text(SearchTexts.apply),
          ),
        ],
      ),
    );
  }
}

/// 최근 검색어 영역 위젯
class RecentKeywordsBar extends StatelessWidget {
  const RecentKeywordsBar({
    super.key,
    required this.keywords,
    required this.onTapKeyword,
    required this.onRemoveKeyword,
    required this.onClearAll,
  });

  final List<String> keywords;
  final ValueChanged<String> onTapKeyword;
  final ValueChanged<String> onRemoveKeyword;
  final VoidCallback onClearAll;

  @override
  Widget build(BuildContext context) {
    if (keywords.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                SearchTexts.recentKeywordsTitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              GestureDetector(
                onTap: onClearAll,
                child: Text(
                  SearchTexts.clearAll,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: keywords.map((kw) {
              return Container(
                padding: const EdgeInsets.only(left: 10, right: 4),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: () => onTapKeyword(kw),
                      child: Text(
                        kw,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 14),
                      onPressed: () => onRemoveKeyword(kw),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      splashRadius: 12,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

/// 결과 건수 및 다중 정렬 드롭다운 헤더 바
class SearchHeaderBar extends StatelessWidget {
  const SearchHeaderBar({
    super.key,
    required this.resultCount,
    required this.sortOptions,
    required this.selectedSort,
    required this.onSortChanged,
    required this.selectedCategory,
  });

  final int resultCount;
  final List<String> sortOptions;
  final String selectedSort;
  final ValueChanged<String> onSortChanged;
  final String selectedCategory;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            SearchTexts.resultCount(selectedCategory, resultCount),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          PopupMenuButton<String>(
            initialValue: selectedSort,
            onSelected: onSortChanged,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            itemBuilder: (context) => [
              for (final opt in sortOptions)
                PopupMenuItem(
                  value: opt,
                  child: Row(
                    children: [
                      if (opt == selectedSort)
                        const Icon(
                          Icons.check,
                          size: 16,
                          color: AppTheme.primary,
                        )
                      else
                        const SizedBox(width: 16),
                      const SizedBox(width: 6),
                      Text(
                        opt,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: opt == selectedSort
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: opt == selectedSort
                              ? AppTheme.primary
                              : colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    selectedSort,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 16,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 검색 결과 없음 안내 위젯
class EmptySearchResultWidget extends StatelessWidget {
  const EmptySearchResultWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 56,
              color: colorScheme.outlineVariant,
            ),
            const SizedBox(height: 16),
            Text(
              SearchTexts.emptyTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              SearchTexts.emptySubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 검색 오류 안내 위젯
class SearchErrorWidget extends StatelessWidget {
  const SearchErrorWidget({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 56,
              color: colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primary,
                side: const BorderSide(color: AppTheme.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                ),
              ),
              child: const Text(SearchTexts.retry),
            ),
          ],
        ),
      ),
    );
  }
}
