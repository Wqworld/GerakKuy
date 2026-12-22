import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Asks for location permission if needed.
/// Returns false when GPS is off, permission is denied, or the platform has
/// no location plugin (for example inside widget tests).
Future<bool> ensureLocationPermission() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  } catch (_) {
    return false;
  }
}

/// One-shot position for centering the map. Null when unavailable.
Future<LatLng?> currentLocation() async {
  if (!await ensureLocationPermission()) return null;
  try {
    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return LatLng(p.latitude, p.longitude);
  } catch (_) {
    return null;
  }
}

/// Live GPS stream configured to stay alive when the app is minimized or the
/// screen turns off (Android foreground service + WakeLock, iOS background mode).
Stream<Position> positionStream({String activityLabel = 'Activity'}) {
  final LocationSettings settings;
  if (defaultTargetPlatform == TargetPlatform.android) {
    settings = AndroidSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5,
      intervalDuration: const Duration(seconds: 2),
      foregroundNotificationConfig: ForegroundNotificationConfig(
        notificationTitle: 'GerakKuy · Recording $activityLabel',
        notificationText: 'GPS aktif di latar belakang',
        notificationChannelName: 'Aktivitas Berlangsung',
        enableWakeLock: true,
        setOngoing: true,
      ),
    );
  } else if (defaultTargetPlatform == TargetPlatform.iOS) {
    settings = AppleSettings(
      accuracy: LocationAccuracy.high,
      activityType: ActivityType.fitness,
      distanceFilter: 5,
      pauseLocationUpdatesAutomatically: false,
      allowBackgroundLocationUpdates: true,
      showBackgroundLocationIndicator: true,
    );
  } else {
    settings = const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5,
    );
  }

  return Geolocator.getPositionStream(locationSettings: settings);
}
