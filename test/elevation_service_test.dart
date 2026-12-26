import 'package:flutter_test/flutter_test.dart';
import 'package:gerakkuy/services/elevation_service.dart';
import 'package:latlong2/latlong.dart';

void main() {
  test('summarizeElevations computes gain, loss, min, max and filters noise', () {
    final profile = summarizeElevations([
      100,
      101.5, // jitter < 3m ignored
      99.0, // jitter < 3m ignored
      110, // +10 from 100
      104, // -6 from 110
      114, // +10 from 104
    ]);

    expect(profile.minM, 99.0);
    expect(profile.maxM, 114.0);
    expect(profile.gainM, 20);
    expect(profile.lossM, 6);
  });

  test('downsamplePoints keeps first, last, and stays within maxCount', () {
    final points = List.generate(
      120,
      (i) => LatLng(-6.17 + i * 0.001, 106.82),
    );
    final sampled = downsamplePoints(points, maxCount: 20);
    expect(sampled.length, 20);
    expect(sampled.first, points.first);
    expect(sampled.last, points.last);
  });
}
