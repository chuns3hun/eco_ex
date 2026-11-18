import 'package:flutter/material.dart';

import '../../core/app_format.dart';
import '../../features/home/home_service.dart';
import '../../models/detail_texts.dart';
import '../../models/material.dart';

/// 타임세일 가격 하락 추이 계단식 선 그래프 (CustomPainter)
class TimesalePriceChart extends StatelessWidget {
  const TimesalePriceChart({
    super.key,
    required this.timesale,
    required this.currentPrice,
    this.now,
  });

  final MaterialTimesale timesale;
  final int currentPrice;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentTime = now ?? DateTime.now();

    final totalSeconds = timesale.deadline
        .difference(timesale.startAt)
        .inSeconds;
    final elapsedSeconds = currentTime.difference(timesale.startAt).inSeconds;
    final progress = totalSeconds > 0
        ? (elapsedSeconds / totalSeconds).clamp(0.0, 1.0)
        : 1.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.35,
        ),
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
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                DetailTexts.chartRange(timesale.startPrice, timesale.minPrice),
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
              painter: _StaircasePriceLinePainter(
                timesale: timesale,
                currentPrice: currentPrice,
                progress: progress,
                lineColor: theme.colorScheme.primary,
                pointColor: theme.colorScheme.primary,
                textColor: theme.colorScheme.onSurfaceVariant,
                startPriceText: AppFormat.won(timesale.startPrice),
                minPriceText: AppFormat.won(timesale.minPrice),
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

class _StaircasePriceLinePainter extends CustomPainter {
  _StaircasePriceLinePainter({
    required this.timesale,
    required this.currentPrice,
    required this.progress,
    required this.lineColor,
    required this.pointColor,
    required this.textColor,
    required this.startPriceText,
    required this.minPriceText,
    required this.currentPriceText,
  });

  final MaterialTimesale timesale;
  final int currentPrice;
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
    final chartWidth = size.width - padX * 2;
    final chartHeight = bottomY - topY;

    // 1) 바닥 최저가 안내 가이드선
    final guidePaint = Paint()
      ..color = lineColor.withValues(alpha: 0.2)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(padX, bottomY),
      Offset(size.width - padX, bottomY),
      guidePaint,
    );

    final priceRange = timesale.startPrice - timesale.minPrice;
    double priceToY(int price) {
      if (priceRange <= 0) return bottomY;
      final ratio = ((price - timesale.minPrice) / priceRange).clamp(0.0, 1.0);
      return bottomY - chartHeight * ratio;
    }

    // 2) 1시간 단위 계단형 가격 하락 경로 (최저가 도달 시 수평선 유지)
    final totalHours = timesale.deadline.difference(timesale.startAt).inHours;
    final hoursCount = totalHours > 0 ? totalHours : 1;

    final path = Path();
    final startY = priceToY(timesale.startPrice);
    path.moveTo(padX, startY);

    for (var h = 0; h < hoursCount; h++) {
      final hourStart = timesale.startAt.add(Duration(hours: h));
      final hourEnd = timesale.startAt.add(Duration(hours: h + 1));
      final priceAtStart = HomeService.currentPrice(timesale, hourStart);
      final priceAtEnd = HomeService.currentPrice(timesale, hourEnd);

      final nextX = padX + chartWidth * ((h + 1) / hoursCount);
      final currentY = priceToY(priceAtStart);
      final nextY = priceToY(priceAtEnd);

      // 이번 시간대 동안 가격 유지 (수평선)
      path.lineTo(nextX, currentY);
      // 다음 시간대로 넘어가는 순간 하락 (수직선, 최저가 도달 시 수평 유지)
      if (currentY != nextY) {
        path.lineTo(nextX, nextY);
      }
    }
    // 마감 시점까지 연결
    path.lineTo(size.width - padX, priceToY(timesale.minPrice));

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(path, linePaint);

    // 3) 현재 가격 포인트 및 원
    final currentX = padX + chartWidth * progress;
    final currentY = priceToY(currentPrice);
    final currentPoint = Offset(currentX, currentY);

    final outerPointPaint = Paint()
      ..color = pointColor.withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;
    final pointPaint = Paint()
      ..color = pointColor
      ..style = PaintingStyle.fill;

    canvas.drawCircle(currentPoint, 8, outerPointPaint);
    canvas.drawCircle(currentPoint, 4.5, pointPaint);

    // 4) 텍스트 라벨
    _drawText(
      canvas,
      size,
      startPriceText,
      Offset(padX, topY - 14),
      Alignment.centerLeft,
    );
    _drawText(
      canvas,
      size,
      minPriceText,
      Offset(size.width - padX, bottomY + 2),
      Alignment.centerRight,
    );
    _drawText(
      canvas,
      size,
      currentPriceText,
      Offset(currentX, currentY - 14),
      Alignment.center,
    );
  }

  /// 글자가 그래프 밖으로 나가지 않게 0 ~ (그래프 너비 - 글자 너비) 사이에 그린다
  void _drawText(
    Canvas canvas,
    Size size,
    String text,
    Offset offset,
    Alignment alignment,
  ) {
    final span = TextSpan(
      text: text,
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.bold,
        color: textColor,
      ),
    );
    final tp = TextPainter(text: span, textDirection: TextDirection.ltr)
      ..layout();
    final dx = offset.dx - tp.width * (alignment.x + 1) / 2;
    final dy = offset.dy;
    final maxX = size.width > tp.width ? size.width - tp.width : 0.0;
    tp.paint(canvas, Offset(dx.clamp(0.0, maxX), dy));
  }

  @override
  bool shouldRepaint(covariant _StaircasePriceLinePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.currentPrice != currentPrice;
}
