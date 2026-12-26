import 'dart:math' as math;

enum MotionSensitivity { low, medium, high }

/// Pure-Dart peak-valley detector for counting reps from phone linear acceleration.
class MotionRepDetector {
  MotionRepDetector({
    this.sensitivity = MotionSensitivity.medium,
    this.cooldown = const Duration(milliseconds: 750),
  });

  MotionSensitivity sensitivity;
  final Duration cooldown;

  int repCount = 0;
  double _filtered = 0;
  bool _abovePeak = false;
  DateTime? _lastRepAt;

  double get threshold => switch (sensitivity) {
    MotionSensitivity.low => 3.2,
    MotionSensitivity.medium => 2.2,
    MotionSensitivity.high => 1.5,
  };

  /// Feeds one linear acceleration sample (m/s^2, gravity removed).
  /// Returns true when a full repetition cycle is completed.
  bool processSample(double x, double y, double z, {DateTime? now}) {
    final magnitude = math.sqrt(x * x + y * y + z * z);
    _filtered = 0.65 * _filtered + 0.35 * magnitude;

    final th = threshold;
    if (!_abovePeak) {
      if (_filtered >= th) {
        _abovePeak = true;
      }
      return false;
    }

    if (_filtered <= th * 0.45) {
      _abovePeak = false;
      final ts = now ?? DateTime.now();
      final last = _lastRepAt;
      if (last == null || ts.difference(last) >= cooldown) {
        _lastRepAt = ts;
        repCount++;
        return true;
      }
    }
    return false;
  }

  void reset() {
    repCount = 0;
    _filtered = 0;
    _abovePeak = false;
    _lastRepAt = null;
  }
}
