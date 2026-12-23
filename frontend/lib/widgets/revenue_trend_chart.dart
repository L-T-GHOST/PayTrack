import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// The smooth gold area/line chart on the Business Insights screen.
/// Hand-painted with CustomPainter so no heavy chart package dependency is needed.
class RevenueTrendChart extends StatelessWidget {
  final List<double> values;
  final List<String> labels;

  const RevenueTrendChart({
    super.key,
    required this.values,
    required this.labels,
  });

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) {
      return Container(
        height: 120,
        alignment: Alignment.center,
        child: const Text('No revenue data for this period', style: AppTextStyles.bodyMuted),
      );
    }

    return Column(
      children: [
        SizedBox(
          height: 120,
          width: double.infinity,
          child: CustomPaint(painter: _RevenueChartPainter(values: values)),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: _buildSpacedLabels(),
        ),
      ],
    );
  }

  List<Widget> _buildSpacedLabels() {
    if (labels.isEmpty) return [];
    if (labels.length <= 7) {
      return labels.map((l) => Text(l, style: AppTextStyles.small)).toList();
    }

    // For 1 month (30 days) or 1 year (12-365 items), select 5-6 evenly distributed labels
    final int count = labels.length <= 14 ? labels.length : 6;
    final double step = (labels.length - 1) / (count - 1);
    final indices = <int>{};
    for (int i = 0; i < count; i++) {
      indices.add((i * step).round().clamp(0, labels.length - 1));
    }
    final sortedIndices = indices.toList()..sort();
    return sortedIndices.map((idx) => Text(labels[idx], style: AppTextStyles.small)).toList();
  }
}

class _RevenueChartPainter extends CustomPainter {
  final List<double> values;
  _RevenueChartPainter({required this.values});

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    final maxV = values.reduce(math.max);
    final minV = values.reduce(math.min);
    final range = (maxV - minV) == 0 ? 1.0 : (maxV - minV);
    final stepX = values.length > 1 ? size.width / (values.length - 1) : size.width;
    const topPad = 12.0;
    const bottomPad = 8.0;
    final usableHeight = size.height - topPad - bottomPad;

    final points = <Offset>[];
    for (int i = 0; i < values.length; i++) {
      final x = values.length > 1 ? i * stepX : size.width / 2;
      final normalized = maxV == 0 ? 0.0 : ((values[i] - minV) / range);
      final y = topPad + usableHeight - (normalized * usableHeight);
      points.add(Offset(x, y));
    }

    if (points.length == 1) {
      final p = points.first;
      final dotPaint = Paint()..color = AppColors.gold..style = PaintingStyle.fill;
      canvas.drawCircle(p, 4, dotPaint);
      return;
    }

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
      linePath.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
    }
    linePath.lineTo(points.last.dx, points.last.dy);

    final fillPath = Path.from(linePath)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.gold.withValues(alpha: 0.35),
          AppColors.gold.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = AppColors.gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(linePath, linePaint);
  }

  @override
  bool shouldRepaint(covariant _RevenueChartPainter oldDelegate) => oldDelegate.values != values;
}
