import 'package:flutter_test/flutter_test.dart';
import 'package:gerakkuy/services/track_recorder.dart';
import 'package:latlong2/latlong.dart';

void main() {
  test('adds distance between accurate fixes', () {
    final r = TrackRecorder();
    r.add(const LatLng(-6.2000, 106.8000), altitude: 10, accuracy: 5);
    r.add(const LatLng(-6.2010, 106.8000), altitude: 10, accuracy: 5);
    // 0.001 deg latitude is roughly 110.6 m near the equator.
    expect(r.distanceM, closeTo(110.6, 1.0));
    expect(r.path.length, 2);
  });

  test('ignores inaccurate fixes', () {
    final r = TrackRecorder();
    expect(r.add(const LatLng(-6.2, 106.8), altitude: 0, accuracy: 80), isFalse);
    expect(r.path, isEmpty);
  });

  test('pause gap is not counted as distance', () {
    final r = TrackRecorder();
    r.add(const LatLng(-6.2000, 106.8000), altitude: 0, accuracy: 5);
    r.breakSegment();
    r.add(const LatLng(-6.2100, 106.8000), altitude: 0, accuracy: 5);
    expect(r.distanceM, 0);
  });

  test('elevation gain ignores small altitude noise', () {
    final r = TrackRecorder();
    const p = LatLng(-6.2, 106.8);
    r.add(p, altitude: 100, accuracy: 5);
    r.add(p, altitude: 101.5, accuracy: 5); // noise, below 3 m step
    r.add(p, altitude: 99, accuracy: 5); // noise
    r.add(p, altitude: 105, accuracy: 5); // +5 from base 100
    r.add(p, altitude: 101, accuracy: 5); // descent, no gain
    expect(r.elevGainM, 5);
  });
}
