import 'package:flutter/material.dart';

/// 아직 만들지 않은 화면에 보여 주는 "준비 중" 공통 화면. (PRD 3-b)
/// 모든 탭이 같이 쓴다. [title]에는 화면 이름(예: 홈)을 넣는다.
class ComingSoonView extends StatelessWidget {
  const ComingSoonView({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.construction_outlined,
            size: 48,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text('준비 중', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            '$title 화면을 만들고 있어요.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
