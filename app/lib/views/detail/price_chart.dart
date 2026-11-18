import 'package:flutter/material.dart';

import '../../core/app_format.dart';
import '../../models/detail_texts.dart';

/// 타임세일 가격 하락 추이 선 그래프 (CustomPainter)
class TimesalePriceChart extends StatelessWidget {
  const TimesalePriceChart({
    super.key,
    required this.startPrice,
    required this.minPrice,
    required this.currentPrice,
    required this.startAt,
    required this.deadline,
    this.now,
  });

  final int startPrice;
  final int minPrice;
  final int currentPrice;
  final DateTime startAt;
  final DateTime deadline;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentTime = now ?? DateTime.now();

    final totalSeconds = deadline.difference(startAt).inSeconds;
    final elapsedSeconds = currentTime.difference(startAt).inSeconds;
    final progress = totalSeconds > 0
        ? (elapsedSeconds / totalSeconds).clamp(0.0, 1.0)
        : 1.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                DetailTexts.chartTitle,
                style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              Text(
                DetailTexts.chartRange(startPrice, minPrice),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 80,
            width: double.infinity,
            child: CustomPaint(
              painter: _PriceLinePainter(
                progress: progress,
                lineColor: theme.colorScheme.primary,
                pointColor: theme.colorScheme.primary,
                textColor: theme.colorScheme.onSurfaceVariant,
                startPriceText: AppFormat.won(startPrice),
                minPriceText: AppFormat.won(minPrice),
                currentPriceText: DetailTexts.chartCurrent(currentPrice),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            DetailTexts.chartDesc,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceLinePainter extends CustomPainter {
  _PriceLinePainter({
    required this.progress,
    required this.lineColor,
    required this.pointColor,
    required this.textColor,
    required this.startPriceText,
    required this.minPriceText,
    required this.currentPriceText,
  });

  final double progress;
  final Color lineColor;
  final Color pointColor;
  final Color textColor;
  final String startPriceText;
  final String minPriceText;
  final String currentPriceText;

  @override
  void paint(Canvas canvas, Size size) {
    const padX = 24.0;
    const topY = 16.0;
    final bottomY = size.height - 18.0;

    final startPoint = const Offset(padX, topY);
    final endPoint = Offset(size.width - padX, bottomY);

    final guidePaint = Paint()
      ..color = lineColor.withValues(alpha: 0.2)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(padX, bottomY), Offset(size.width - padX, bottomY), guidePaint);

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(startPoint, endPoint, linePaint);

    final currentX = padX + (size.width - padX * 2) * progress;
    final currentY = topY + (bottomY - topY) * progress;
    final currentPoint = Offset(currentX, currentY);

    final pointPaint = Paint()
      ..color = pointColor
      ..style = PaintingStyle.fill;
    final outerPointPaint = Paint()
      ..color = pointColor.withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(currentPoint, 8, outerPointPaint);
    canvas.drawCircle(currentPoint, 4.5, pointPaint);

    _drawText(canvas, startPriceText, Offset(padX, topY - 14), Alignment.centerLeft);
    _drawText(canvas, minPriceText, Offset(size.width - padX, bottomY + 2), Alignment.centerRight);
    _drawText(canvas, currentPriceText, Offset(currentX, currentY - 14), Alignment.center);
  }

  void _drawText(Canvas canvas, String text, Offset offset, Alignment alignment) {
    final span = TextSpan(
      text: text,
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.bold,
        color: textColor,
      ),
    );
    final tp = TextPainter(text: span, textDirection: TextDirection.ltr)..layout();
    final dx = offset.dx - tp.width * (alignment.x + 1) / 2;
    final dy = offset.dy;
    tp.paint(canvas, Offset(dx.clamp(0.0, 300.0), dy));
  }

  @override
  bool shouldRepaint(covariant _PriceLinePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
