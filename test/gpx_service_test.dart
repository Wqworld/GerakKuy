import 'package:flutter_test/flutter_test.dart';
import 'package:gerakkuy/services/gpx_service.dart';
import 'package:latlong2/latlong.dart';

void main() {
  test('exports and parses GPX 1.1 track round-trip', () {
    const points = [
      LatLng(-6.7055, 106.9420),
      LatLng(-6.7018, 106.9462),
      LatLng(-6.6975, 106.9498),
    ];
    const elevations = [1200.5, 1280.0, 1365.2];

    final xml = exportRouteToGpx(
      name: 'Pine Ridge Trail',
      category: 'Hiking',
      points: points,
      elevations: elevations,
    );
    expect(xml, contains('<gpx'));
    expect(xml, contains('Pine Ridge Trail'));

    final parsed = parseGpxXml(xml);
    expect(parsed, isNotNull);
    expect(parsed!.name, 'Pine Ridge Trail');
    expect(parsed.points.length, 3);
    expect(parsed.points[1].latitude, closeTo(-6.7018, 0.0001));
    expect(parsed.elevations.length, 3);
    expect(parsed.elevations[2], closeTo(1365.2, 0.1));
  });

  test('parseGpxXml supports <rtept> route fallback and rejects invalid XML', () {
    const rteXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<gpx version="1.1">
  <rte>
    <name>Loop Taman</name>
    <rtept lat="-6.1754" lon="106.8272"><ele>12</ele></rtept>
    <rtept lat="-6.1720" lon="106.8295"><ele>16</ele></rtept>
  </rte>
</gpx>
''';
    final parsed = parseGpxXml(rteXml);
    expect(parsed, isNotNull);
    expect(parsed!.name, 'Loop Taman');
    expect(parsed.points.length, 2);
    expect(parseGpxXml('<invalid'), isNull);
  });
}
