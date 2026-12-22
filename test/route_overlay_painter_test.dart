import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerakkuy/widgets/route_overlay_painter.dart';
import 'package:latlong2/latlong.dart';

void main() {
  test('returns empty list when fewer than 2 points', () {
    expect(normalizeRoutePoints(const [], const Size(200, 200)), isEmpty);
    expect(
      normalizeRoutePoints(
        const [LatLng(-6.1754, 106.8272)],
        const Size(200, 200),
      ),
      isEmpty,
    );
  });

  test('normalizes route with North at top and preserves bounds', () {
    const size = Size(200, 200);
    const points = [
      LatLng(-6.1800, 106.8200), // South-West
      LatLng(-6.1700, 106.8300), // North-East
    ];

    final offsets = normalizeRoutePoints(points, size, padding: 20);
    expect(offsets.length, 2);
    // Higher latitude (North) must have smaller Y than South.
    expect(offsets[1].dy, lessThan(offsets[0].dy));
    // Higher longitude (East) must have larger X than West.
    expect(offsets[1].dx, greaterThan(offsets[0].dx));
    for (final o in offsets) {
      expect(o.dx.isFinite && o.dy.isFinite, isTrue);
      expect(o.dx, inInclusiveRange(20, 180));
      expect(o.dy, inInclusiveRange(20, 180));
    }
  });

  test('handles straight horizontal and vertical lines without NaN', () {
    const size = Size(200, 120);
    final vertical = normalizeRoutePoints(
      const [LatLng(-6.18, 106.82), LatLng(-6.17, 106.82)],
      size,
      padding: 16,
    );
    expect(vertical.length, 2);
    expect(vertical[0].dx, closeTo(100, 0.01));
    expect(vertical[1].dx, closeTo(100, 0.01));
    expect(vertical[1].dy, lessThan(vertical[0].dy));

    final horizontal = normalizeRoutePoints(
      const [LatLng(-6.17, 106.82), LatLng(-6.17, 106.83)],
      size,
      padding: 16,
    );
    expect(horizontal.length, 2);
    expect(horizontal[0].dy, closeTo(60, 0.01));
    expect(horizontal[1].dy, closeTo(60, 0.01));
    expect(horizontal[1].dx, greaterThan(horizontal[0].dx));
  });
}
