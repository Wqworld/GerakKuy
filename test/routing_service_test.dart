import 'package:flutter_test/flutter_test.dart';
import 'package:gerakkuy/services/routing_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';

void main() {
  test('parseOsrmGeoJson converts [lon, lat] pairs to LatLng', () {
    final json = {
      'routes': [
        {
          'geometry': {
            'coordinates': [
              [106.8272, -6.1754],
              [106.8295, -6.1720],
              [106.8310, -6.1700],
            ],
          },
        },
      ],
    };

    final pts = parseOsrmGeoJson(json);
    expect(pts.length, 3);
    expect(pts.first.latitude, closeTo(-6.1754, 0.0001));
    expect(pts.first.longitude, closeTo(106.8272, 0.0001));
    expect(pts.last.latitude, closeTo(-6.1700, 0.0001));
  });

  test('routeFootSegment falls back to straight line on HTTP error', () async {
    final mockClient = MockClient((_) async => http.Response('error', 503));
    const from = LatLng(-6.1754, 106.8272);
    const to = LatLng(-6.1720, 106.8295);

    final result = await routeFootSegment(from, to, client: mockClient);
    expect(result.snappedToRoad, isFalse);
    expect(result.points, [from, to]);
  });

  test('routeFootSegment returns snapped road geometry on HTTP 200', () async {
    final mockClient = MockClient(
      (_) async => http.Response(
        '{"routes":[{"geometry":{"coordinates":[[106.82, -6.17],[106.825,-6.171],[106.83,-6.172]]}}]}',
        200,
      ),
    );
    final result = await routeFootSegment(
      const LatLng(-6.17, 106.82),
      const LatLng(-6.172, 106.83),
      client: mockClient,
    );
    expect(result.snappedToRoad, isTrue);
    expect(result.points.length, 3);
  });
}
