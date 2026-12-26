import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class RouteSnapResult {
  const RouteSnapResult({
    required this.points,
    required this.snappedToRoad,
  });

  final List<LatLng> points;
  final bool snappedToRoad;
}

/// Extracts `LatLng(lat, lon)` points from an OSRM GeoJSON route payload.
List<LatLng> parseOsrmGeoJson(Map<String, dynamic> json) {
  final routes = json['routes'];
  if (routes is! List || routes.isEmpty) return const [];
  final first = routes.first;
  if (first is! Map) return const [];
  final geometry = first['geometry'];
  if (geometry is! Map) return const [];
  final coords = geometry['coordinates'];
  if (coords is! List) return const [];

  final points = <LatLng>[];
  for (final pair in coords) {
    if (pair is List && pair.length >= 2) {
      final lon = (pair[0] as num?)?.toDouble();
      final lat = (pair[1] as num?)?.toDouble();
      if (lat != null && lon != null) {
        points.add(LatLng(lat, lon));
      }
    }
  }
  return points;
}

/// Routes between [from] and [to] along pedestrian-friendly OpenStreetMap ways
/// (avoids motorways, prefers footway/path/residential/service).
/// Falls back to a straight line when offline or when no path is found.
Future<RouteSnapResult> routeFootSegment(
  LatLng from,
  LatLng to, {
  http.Client? client,
}) async {
  final httpClient = client ?? http.Client();
  final shouldClose = client == null;
  try {
    final uri = Uri.parse(
      'https://routing.openstreetmap.de/routed-foot/route/v1/foot/'
      '${from.longitude},${from.latitude};${to.longitude},${to.latitude}'
      '?overview=full&geometries=geojson',
    );
    final res = await httpClient
        .get(
          uri,
          headers: const {'User-Agent': 'GerakKuy/1.0 (com.example.gerakkuy)'},
        )
        .timeout(const Duration(seconds: 8));

    if (res.statusCode == 200) {
      final decoded = jsonDecode(res.body);
      if (decoded is Map<String, dynamic>) {
        final snapped = parseOsrmGeoJson(decoded);
        if (snapped.length >= 2) {
          return RouteSnapResult(points: snapped, snappedToRoad: true);
        }
      }
    }
  } catch (_) {
    // Offline/timeout/rate-limit: fall back to straight line below.
  } finally {
    if (shouldClose) httpClient.close();
  }

  return RouteSnapResult(points: [from, to], snappedToRoad: false);
}
