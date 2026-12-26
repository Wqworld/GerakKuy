import 'package:latlong2/latlong.dart';

/// Turns raw GPS fixes into a route, distance and elevation gain.
/// Pure Dart (no plugins) so it can be unit tested.
class TrackRecorder {
  static const maxAccuracyM = 30.0;
  static const altitudeStepM = 3.0;
  static const _distance = Distance(roundResult: false);

  final List<LatLng> path = [];
  final List<double> altitudes = [];
  double distanceM = 0;
  double elevGainM = 0;

  LatLng? _last;
  double? _altitudeBase;

  // shortcut: drops fixes worse than 30 m, no smoothing; add a Kalman filter if tracks look jagged.
  /// Returns false when the fix is too inaccurate and was ignored.
  bool add(LatLng point, {required double altitude, required double accuracy}) {
    if (accuracy > maxAccuracyM) return false;

    final last = _last;
    if (last != null) distanceM += _distance(last, point);

    // GPS altitude is noisy: only count changes of at least 3 m.
    final base = _altitudeBase;
    if (base == null) {
      _altitudeBase = altitude;
    } else if ((altitude - base).abs() >= altitudeStepM) {
      if (altitude > base) elevGainM += altitude - base;
      _altitudeBase = altitude;
    }

    path.add(point);
    altitudes.add(altitude);
    _last = point;
    return true;
  }

  /// Call on pause so the distance walked while paused is not counted.
  void breakSegment() => _last = null;
}
