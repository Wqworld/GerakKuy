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

/// Live GPS stream used while recording. Emits a new fix every 5 m.
Stream<Position> positionStream() => Geolocator.getPositionStream(
  locationSettings: const LocationSettings(
    accuracy: LocationAccuracy.high,
    distanceFilter: 5,
  ),
);
