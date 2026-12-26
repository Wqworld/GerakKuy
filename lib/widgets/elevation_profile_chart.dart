import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:gerakkuy/services/elevation_service.dart';
import 'package:gerakkuy/theme/app_colors.dart';

class ElevationProfileChart extends StatelessWidget {
  const ElevationProfileChart({
    super.key,
    required this.elevations,
    required this.accentColor,
    this.height = 76,
    this.compact = false,
  });

  final List<double> elevations;
  final Color accentColor;
  final double height;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (elevations.length < 2) return const SizedBox.shrink();

    final profile = summarizeElevations(elevations);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 10 : 14),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.landscape_rounded, size: 15, color: accentColor),
              const SizedBox(width: 6),
              const Text(
                'Elevation Profile',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              Text(
                '+${profile.gainM}m / -${profile.lossM}m',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: accentColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: height,
            width: double.infinity,
            child: CustomPaint(
              painter: _ElevationPainter(
                elevations: elevations,
                accentColor: accentColor,
                minM: profile.minM,
                maxM: profile.maxM,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Min ${profile.minM.round()} mdpl',
                style: const TextStyle(fontSize: 10, color: AppColors.muted),
              ),
              Text(
                'Max ${profile.maxM.round()} mdpl',
                style: const TextStyle(fontSize: 10, color: AppColors.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ElevationPainter extends CustomPainter {
  const _ElevationPainter({
    required this.elevations,
    required this.accentColor,
    required this.minM,
    required this.maxM,
  });

  final List<double> elevations;
  final Color accentColor;
  final double minM;
  final double maxM;

  @override
  void paint(Canvas canvas, Size size) {
    if (elevations.length < 2) return;

    final span = math.max(1.0, maxM - minM);
    const topPad = 6.0;
    final drawH = math.max(1.0, size.height - topPad * 2);

    final linePath = Path();
    for (var i = 0; i < elevations.length; i++) {
      final x = (i / (elevations.length - 1)) * size.width;
      final normalized = (elevations[i] - minM) / span;
      final y = size.height - topPad - normalized * drawH;
      if (i == 0) {
        linePath.moveTo(x, y);
      } else {
        linePath.lineTo(x, y);
      }
    }

    final fillPath = Path.from(linePath)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accentColor.withValues(alpha: 0.28),
          accentColor.withValues(alpha: 0.02),
        ],
      ).createShader(Offset.zero & size);

    final linePaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(linePath, linePaint);
  }

  @override
  bool shouldRepaint(covariant _ElevationPainter oldDelegate) {
    return oldDelegate.elevations != elevations ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.minM != minM ||
        oldDelegate.maxM != maxM;
  }
}
