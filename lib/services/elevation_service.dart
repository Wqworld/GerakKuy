import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class ElevationProfile {
  const ElevationProfile({
    required this.elevations,
    required this.gainM,
    required this.lossM,
    required this.minM,
    required this.maxM,
  });

  final List<double> elevations;
  final int gainM;
  final int lossM;
  final double minM;
  final double maxM;
}

/// Computes elevation gain/loss/min/max while filtering GPS/DEM jitter below [stepThresholdM].
ElevationProfile summarizeElevations(
  List<double> elevations, {
  double stepThresholdM = 3.0,
}) {
  if (elevations.isEmpty) {
    return const ElevationProfile(
      elevations: [],
      gainM: 0,
      lossM: 0,
      minM: 0,
      maxM: 0,
    );
  }

  var minM = elevations.first;
  var maxM = elevations.first;
  var base = elevations.first;
  var gain = 0.0;
  var loss = 0.0;

  for (var i = 1; i < elevations.length; i++) {
    final e = elevations[i];
    if (e < minM) minM = e;
    if (e > maxM) maxM = e;

    final diff = e - base;
    if (diff.abs() >= stepThresholdM) {
      if (diff > 0) {
        gain += diff;
      } else {
        loss += -diff;
      }
      base = e;
    }
  }

  return ElevationProfile(
    elevations: List<double>.unmodifiable(elevations),
    gainM: gain.round(),
    lossM: loss.round(),
    minM: minM,
    maxM: maxM,
  );
}

/// Evenly samples [points] to at most [maxCount], always keeping first and last.
List<LatLng> downsamplePoints(List<LatLng> points, {int maxCount = 80}) {
  if (points.length <= maxCount || maxCount < 2) {
    return List<LatLng>.from(points);
  }
  final result = <LatLng>[];
  final step = (points.length - 1) / (maxCount - 1);
  for (var i = 0; i < maxCount; i++) {
    final idx = math.min((i * step).round(), points.length - 1);
    result.add(points[idx]);
  }
  return result;
}

/// Fetches terrain elevations from Open-Meteo Elevation API (free, no API key).
/// Returns null when offline or when the API responds with an error.
Future<ElevationProfile?> fetchElevationProfile(
  List<LatLng> points, {
  http.Client? client,
}) async {
  if (points.length < 2) return null;

  final sampled = downsamplePoints(points, maxCount: 80);
  final lats = sampled.map((p) => p.latitude.toStringAsFixed(5)).join(',');
  final lons = sampled.map((p) => p.longitude.toStringAsFixed(5)).join(',');

  final httpClient = client ?? http.Client();
  final shouldClose = client == null;
  try {
    final uri = Uri.parse(
      'https://api.open-meteo.com/v1/elevation?latitude=$lats&longitude=$lons',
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
        final raw = decoded['elevation'];
        if (raw is List && raw.length >= 2) {
          final elevations = raw
              .map((v) => (v as num?)?.toDouble())
              .whereType<double>()
              .toList();
          if (elevations.length >= 2) {
            return summarizeElevations(elevations);
          }
        }
      }
    }
  } catch (_) {
    // Offline or timeout: caller can keep existing/manual elevation value.
  } finally {
    if (shouldClose) httpClient.close();
  }

  return null;
}
