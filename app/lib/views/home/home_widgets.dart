import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/app_format.dart';
import '../../core/app_theme.dart';
import '../../models/home_texts.dart';
import '../../models/material.dart';

/// 앱 홈의 작은 위젯: 구역 제목, 자재 카드, 카드 줄, 카테고리 아이콘. (앱 홈 PRD 4장)

/// 구역 제목: 굵은 제목 + 옆에 작은 초록 글씨 (누를 수 있으면 오른쪽 끝)
class HomeSectionTitle extends StatelessWidget {
  const HomeSectionTitle({
    super.key,
    required this.title,
    required this.subtitle,
    this.onSubtitleTap,
  });

  final String title;
  final String subtitle;

  /// "전체보기"처럼 누를 수 있는 글씨면 오른쪽 끝에 둔다
  final VoidCallback? onSubtitleTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final small = Text(
      subtitle,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.primary,
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(width: 6),
          if (onSubtitleTap == null)
            small
          else ...[
            const Spacer(),
            InkWell(onTap: onSubtitleTap, child: small),
          ],
        ],
      ),
    );
  }
}

/// 카드 줄: 화면에 카드 2개 너비로 보이고 옆으로 민다 (PRD 3-b)
class HomeCardRow extends StatelessWidget {
  const HomeCardRow({super.key, required this.cards});

  final List<Widget> cards;

  static const double gap = 12;

  /// 사진 아래 글자 칸 높이 (상품명, 정보 줄, 가격, 배지)
  static const double textHeight = 116;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - gap) / 2;
        return SizedBox(
          height: width * HomeMaterialCard.photoRatio + textHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: cards.length,
            separatorBuilder: (_, _) => const SizedBox(width: gap),
            itemBuilder: (_, i) => SizedBox(width: width, child: cards[i]),
          ),
        );
      },
    );
  }
}

/// 자재 카드: 사진(카테고리 배지), 상품명, 정보 줄, 가격(+취소선), 배지 (PRD 3-d)
/// 카드 글자는 HomeTexts가 만든다.
class HomeMaterialCard extends StatelessWidget {
  const HomeMaterialCard({
    super.key,
    required this.item,
    required this.now,
    required this.onTap,
  });

  /// 사진 높이 = 카드 너비 × 0.75 (4:3)
  static const double photoRatio = 0.75;

  final MaterialItem item;

  /// 지금 시각 (타임세일 남은 시간을 계산한다)
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final radius = BorderRadius.circular(AppTheme.radius);
    final strikePrice = item.strikePrice;
    return InkWell(
      onTap: onTap,
      borderRadius: radius,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1 / photoRatio,
            child: ClipRRect(
              borderRadius: radius,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _Photo(url: item.photoUrl),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: _Tag(
                      text: item.category,
                      background: colors.surfaceContainerLowest,
                      foreground: colors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            item.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            HomeTexts.info(item),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                HomeTexts.price(item),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: 4),
              if (strikePrice != null)
                Flexible(
                  child: Text(
                    AppFormat.won(strikePrice),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          _badge(colors),
        ],
      ),
    );
  }

  /// 정가: 초록 "고정가", 타임세일: 빨간 남은 시간, 마감: 회색 (PRD 4장)
  Widget _badge(ColorScheme colors) {
    final timesale = item.timesale;
    if (timesale == null) {
      return _Tag(
        text: HomeTexts.fixedBadge,
        icon: Icons.schedule,
        background: colors.primary.withValues(alpha: 0.12),
        foreground: colors.primary,
      );
    }
    if (HomeTexts.isEnded(timesale.deadline, now)) {
      return _Tag(
        text: HomeTexts.endedBadge,
        background: colors.surfaceContainerHighest,
        foreground: colors.onSurfaceVariant,
      );
    }
    return _Tag(
      text: HomeTexts.remaining(timesale.deadline, now),
      icon: Icons.timer_outlined,
      background: colors.error.withValues(alpha: 0.1),
      foreground: colors.error,
    );
  }
}

/// 사진: 인터넷 주소면 인터넷 사진, 아니면 폰 안의 파일. 없거나 못 불러오면 회색 상자 (PRD 3-i)
class _Photo extends StatelessWidget {
  const _Photo({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final empty = ColoredBox(
      key: const Key('home_photo_empty'),
      color: colors.surfaceContainerHighest,
      child: Icon(Icons.image_outlined, color: colors.onSurfaceVariant),
    );
    final path = url;
    if (path == null || path.isEmpty) return empty;
    Widget onError(BuildContext _, Object _, StackTrace? _) => empty;
    return path.startsWith('http')
        ? Image.network(path, fit: BoxFit.cover, errorBuilder: onError)
        : Image.file(File(path), fit: BoxFit.cover, errorBuilder: onError);
  }
}

/// 작은 둥근 배지 (아이콘 + 글자)
class _Tag extends StatelessWidget {
  const _Tag({
    required this.text,
    required this.background,
    required this.foreground,
    this.icon,
  });

  final String text;
  final Color background;
  final Color foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppTheme.radius / 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: foreground, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

/// 카테고리 아이콘 5개 한 줄 (PRD 3-g)
class HomeCategoryRow extends StatelessWidget {
  const HomeCategoryRow({
    super.key,
    required this.categories,
    required this.onTap,
  });

  final List<String> categories;
  final ValueChanged<String> onTap;

  /// 카테고리 → 아이콘 (Figma 모양에 가까운 Material 아이콘)
  static const Map<String, IconData> icons = {
    '목재': Icons.park_outlined,
    '금속': Icons.hardware_outlined,
    '가전': Icons.desktop_windows_outlined,
    '가구': Icons.chair_outlined,
    '물류': Icons.local_shipping_outlined,
  };

  static const double _box = 52;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      children: [
        for (final category in categories)
          Expanded(
            child: InkWell(
              key: Key('home_category_$category'),
              onTap: () => onTap(category),
              borderRadius: BorderRadius.circular(AppTheme.radius),
              child: Column(
                children: [
                  Container(
                    width: _box,
                    height: _box,
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                    ),
                    child: Icon(
                      icons[category] ?? Icons.category_outlined,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(category, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// 안내: 회색 아이콘 + 글자 (+ 버튼). 빈 목록, 불러오기 실패 (PRD 3-i)
class HomeMessage extends StatelessWidget {
  const HomeMessage({
    super.key,
    this.icon,
    required this.text,
    this.buttonText,
    this.onButton,
  });

  final IconData? icon;
  final String text;
  final String? buttonText;
  final VoidCallback? onButton;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 40, color: colors.onSurfaceVariant),
            const SizedBox(height: 8),
          ],
          Text(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          if (buttonText != null) ...[
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('home_retry'),
              onPressed: onButton,
              child: Text(buttonText!),
            ),
          ],
        ],
      ),
    );
  }
}
