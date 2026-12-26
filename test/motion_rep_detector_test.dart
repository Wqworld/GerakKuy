import 'package:flutter_test/flutter_test.dart';
import 'package:gerakkuy/services/motion_rep_detector.dart';

void main() {
  test('counts one rep per peak-valley cycle and respects cooldown', () {
    final detector = MotionRepDetector(
      sensitivity: MotionSensitivity.medium,
      cooldown: const Duration(milliseconds: 750),
    );
    final t0 = DateTime(2026, 12, 23, 17, 0, 0);

    // Cycle 1: ramp above threshold (2.2), then settle below 0.99.
    expect(detector.processSample(4.0, 0, 0, now: t0), isFalse);
    expect(detector.processSample(5.0, 0, 0, now: t0.add(const Duration(milliseconds: 100))), isFalse);
    expect(detector.processSample(0, 0, 0, now: t0.add(const Duration(milliseconds: 300))), isFalse);
    expect(detector.processSample(0, 0, 0, now: t0.add(const Duration(milliseconds: 400))), isFalse);
    final counted = detector.processSample(0, 0, 0, now: t0.add(const Duration(milliseconds: 500)));
    expect(counted, isTrue);
    expect(detector.repCount, 1);

    // Too-soon second cycle inside 750ms cooldown must be ignored.
    detector.processSample(6.0, 0, 0, now: t0.add(const Duration(milliseconds: 700)));
    detector.processSample(6.0, 0, 0, now: t0.add(const Duration(milliseconds: 750)));
    detector.processSample(0, 0, 0, now: t0.add(const Duration(milliseconds: 800)));
    detector.processSample(0, 0, 0, now: t0.add(const Duration(milliseconds: 850)));
    detector.processSample(0, 0, 0, now: t0.add(const Duration(milliseconds: 900)));
    detector.processSample(0, 0, 0, now: t0.add(const Duration(milliseconds: 950)));
    expect(detector.repCount, 1);

    // After cooldown expires, a new cycle counts as rep 2.
    detector.processSample(6.0, 0, 0, now: t0.add(const Duration(milliseconds: 1400)));
    detector.processSample(6.0, 0, 0, now: t0.add(const Duration(milliseconds: 1450)));
    detector.processSample(0, 0, 0, now: t0.add(const Duration(milliseconds: 1550)));
    detector.processSample(0, 0, 0, now: t0.add(const Duration(milliseconds: 1650)));
    detector.processSample(0, 0, 0, now: t0.add(const Duration(milliseconds: 1750)));
    detector.processSample(0, 0, 0, now: t0.add(const Duration(milliseconds: 1850)));
    expect(detector.repCount, 2);
  });

  test('ignores minor jitter below threshold', () {
    final detector = MotionRepDetector(sensitivity: MotionSensitivity.low);
    for (var i = 0; i < 10; i++) {
      expect(detector.processSample(0.8, 0.5, 0.2), isFalse);
    }
    expect(detector.repCount, 0);
  });
}
