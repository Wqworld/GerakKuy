import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' show LatLng;

/// Projects GPS [points] onto a 2D canvas of [size] while preserving aspect
/// ratio and keeping North pointing upward. Returns empty if fewer than 2 points.
List<Offset> normalizeRoutePoints(
  List<LatLng> points,
  Size size, {
  double padding = 24,
}) {
  if (points.length < 2) return const [];

  final avgLat =
      points.map((p) => p.latitude).reduce((a, b) => a + b) / points.length;
  final cosLat = math.cos(avgLat * math.pi / 180.0).abs().clamp(0.01, 1.0);

  double minX = double.infinity;
  double maxX = double.negativeInfinity;
  double minY = double.infinity;
  double maxY = double.negativeInfinity;

  final projected = <Offset>[];
  for (final p in points) {
    final x = p.longitude * cosLat;
    final y = p.latitude;
    projected.add(Offset(x, y));
    if (x < minX) minX = x;
    if (x > maxX) maxX = x;
    if (y < minY) minY = y;
    if (y > maxY) maxY = y;
  }

  final drawW = math.max(1.0, size.width - padding * 2);
  final drawH = math.max(1.0, size.height - padding * 2);
  final spanX = maxX - minX;
  final spanY = maxY - minY;

  final double scale;
  if (spanX == 0 && spanY == 0) {
    scale = 0;
  } else if (spanX == 0) {
    scale = drawH / spanY;
  } else if (spanY == 0) {
    scale = drawW / spanX;
  } else {
    scale = math.min(drawW / spanX, drawH / spanY);
  }

  final offsetX = (size.width - spanX * scale) / 2;
  final offsetY = (size.height - spanY * scale) / 2;

  return projected.map((pt) {
    final px = offsetX + (pt.dx - minX) * scale;
    // Flip Y so higher latitude (North) renders near the top of the canvas.
    final py = offsetY + (maxY - pt.dy) * scale;
    return Offset(px, py);
  }).toList();
}

/// Draws a normalized GPS polyline (with subtle glow) over photos or transparent PNGs.
class RouteOverlayPainter extends CustomPainter {
  const RouteOverlayPainter({
    required this.points,
    required this.lineColor,
    this.strokeWidth = 4.5,
    this.padding = 24,
  });

  final List<LatLng> points;
  final Color lineColor;
  final double strokeWidth;
  final double padding;

  @override
  void paint(Canvas canvas, Size size) {
    final offsets = normalizeRoutePoints(points, size, padding: padding);
    final Path path;

    Offset startPoint;
    Offset endPoint;

    if (offsets.length >= 2) {
      path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
      for (var i = 1; i < offsets.length; i++) {
        path.lineTo(offsets[i].dx, offsets[i].dy);
      }
      startPoint = offsets.first;
      endPoint = offsets.last;
    } else {
      // Fallback preview curve when a session has < 2 GPS points (e.g. indoor test).
      final sx = size.width * 0.14;
      final sy = size.height * 0.72;
      final ex = size.width * 0.86;
      final ey = size.height * 0.34;
      path = Path()
        ..moveTo(sx, sy)
        ..cubicTo(
          size.width * 0.34,
          size.height * 0.18,
          size.width * 0.62,
          size.height * 0.86,
          ex,
          ey,
        );
      startPoint = Offset(sx, sy);
      endPoint = Offset(ex, ey);
    }

    final glowPaint = Paint()
      ..color = lineColor.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final linePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, glowPaint);
    canvas.drawPath(path, linePaint);

    // Start & end markers for visual orientation.
    canvas.drawCircle(
      startPoint,
      5,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      endPoint,
      6.5,
      Paint()..color = lineColor,
    );
    canvas.drawCircle(
      endPoint,
      3,
      Paint()..color = Colors.black.withValues(alpha: 0.65),
    );
  }

  @override
  bool shouldRepaint(covariant RouteOverlayPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.padding != padding;
  }
}

/// Preview-only checkerboard drawn behind the RepaintBoundary in Transparent PNG mode.
class CheckerboardPainter extends CustomPainter {
  const CheckerboardPainter({this.cellSize = 14});

  final double cellSize;

  @override
  void paint(Canvas canvas, Size size) {
    final light = Paint()..color = const Color(0xFF2B302E);
    final dark = Paint()..color = const Color(0xFF1D211F);

    final cols = (size.width / cellSize).ceil();
    final rows = (size.height / cellSize).ceil();

    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final rect = Rect.fromLTWH(
          c * cellSize,
          r * cellSize,
          cellSize,
          cellSize,
        );
        canvas.drawRect(rect, (r + c).isEven ? light : dark);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CheckerboardPainter oldDelegate) =>
      oldDelegate.cellSize != cellSize;
}
