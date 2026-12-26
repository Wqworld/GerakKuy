import 'dart:io';

import 'package:latlong2/latlong.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:xml/xml.dart';

class ParsedGpxRoute {
  const ParsedGpxRoute({
    required this.name,
    required this.points,
    required this.elevations,
  });

  final String name;
  final List<LatLng> points;
  final List<double> elevations;
}

/// Generates a standards-compliant GPX 1.1 track XML string.
String exportRouteToGpx({
  required String name,
  required String category,
  required List<LatLng> points,
  List<double> elevations = const [],
}) {
  final builder = XmlBuilder();
  builder.processing('xml', 'version="1.0" encoding="UTF-8"');
  builder.element(
    'gpx',
    attributes: {
      'version': '1.1',
      'creator': 'GerakKuy',
      'xmlns': 'http://www.topografix.com/GPX/1/1',
    },
    nest: () {
      builder.element(
        'trk',
        nest: () {
          builder.element('name', nest: name);
          builder.element('type', nest: category);
          builder.element(
            'trkseg',
            nest: () {
              for (var i = 0; i < points.length; i++) {
                final pt = points[i];
                final hasEle = i < elevations.length;
                builder.element(
                  'trkpt',
                  attributes: {
                    'lat': pt.latitude.toStringAsFixed(6),
                    'lon': pt.longitude.toStringAsFixed(6),
                  },
                  nest: hasEle
                      ? () {
                          builder.element(
                            'ele',
                            nest: elevations[i].toStringAsFixed(1),
                          );
                        }
                      : null,
                );
              }
            },
          );
        },
      );
    },
  );
  return builder.buildDocument().toXmlString(pretty: true);
}

/// Parses GPX 1.1 tracks (`<trkpt>`) or routes (`<rtept>`).
/// Returns null if the XML is invalid or has fewer than 2 coordinates.
ParsedGpxRoute? parseGpxXml(String xmlContent) {
  try {
    final doc = XmlDocument.parse(xmlContent);
    var ptElements = doc.findAllElements('trkpt').toList();
    if (ptElements.isEmpty) {
      ptElements = doc.findAllElements('rtept').toList();
    }
    if (ptElements.length < 2) return null;

    final points = <LatLng>[];
    final elevations = <double>[];
    var allHaveElevation = true;

    for (final el in ptElements) {
      final lat = double.tryParse(el.getAttribute('lat') ?? '');
      final lon = double.tryParse(el.getAttribute('lon') ?? '');
      if (lat == null || lon == null) continue;
      points.add(LatLng(lat, lon));

      final eleText = el.getElement('ele')?.innerText.trim();
      final ele = eleText != null ? double.tryParse(eleText) : null;
      if (ele != null) {
        elevations.add(ele);
      } else {
        allHaveElevation = false;
      }
    }

    if (points.length < 2) return null;

    String name = 'Imported GPX';
    final nameEl = doc.findAllElements('name');
    if (nameEl.isNotEmpty) {
      final candidate = nameEl.first.innerText.trim();
      if (candidate.isNotEmpty) name = candidate;
    }

    return ParsedGpxRoute(
      name: name,
      points: points,
      elevations: allHaveElevation && elevations.length == points.length
          ? elevations
          : const [],
    );
  } catch (_) {
    return null;
  }
}

Future<void> shareGpxFile({
  required String name,
  required String category,
  required List<LatLng> points,
  List<double> elevations = const [],
}) async {
  final xml = exportRouteToGpx(
    name: name,
    category: category,
    points: points,
    elevations: elevations,
  );
  final safeName = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/gerakkuy_$safeName.gpx');
  await file.writeAsString(xml, flush: true);

  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: 'application/gpx+xml')],
      text: '$name ($category GPX) · GerakKuy',
    ),
  );
}
