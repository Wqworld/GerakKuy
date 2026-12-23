import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gerakkuy/models/templates.dart';
import 'package:gerakkuy/services/template_storage.dart';
import 'package:latlong2/latlong.dart';

void main() {
  test('computeRouteDistanceKm and estimateDurationMinutes calculate accurately', () {
    expect(computeRouteDistanceKm(const []), 0);
    expect(
      computeRouteDistanceKm(const [LatLng(-6.1754, 106.8272)]),
      0,
    );

    final distKm = computeRouteDistanceKm(const [
      LatLng(-6.2000, 106.8000),
      LatLng(-6.2100, 106.8000),
    ]);
    // 0.01 deg latitude is roughly 1.106 km near the equator.
    expect(distKm, closeTo(1.106, 0.02));
    expect(estimateDurationMinutes(5.0, isHiking: false), 30);
    expect(estimateDurationMinutes(5.0, isHiking: true), 70);
  });

  test('TemplateStorage saves and loads custom run, hike, and gym templates', () async {
    final tempDir = await Directory.systemTemp.createTemp('gerakkuy_tpl_');
    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    final storage = TemplateStorage(directoryProvider: () async => tempDir);

    // Defaults populate when no file exists yet.
    final defaults = await storage.load();
    expect(defaults.runRoutes.length, greaterThanOrEqualTo(2));
    expect(defaults.hikeRoutes.length, greaterThanOrEqualTo(2));
    expect(defaults.gymTemplates.length, greaterThanOrEqualTo(3));

    final custom = TemplateBundle(
      runRoutes: [
        const RouteTemplate(
          id: 'r1',
          name: 'Loop Kompleks',
          category: 'Run',
          difficulty: 'Flat',
          elevGainM: 12,
          points: [LatLng(-6.17, 106.82), LatLng(-6.18, 106.83)],
        ),
      ],
      hikeRoutes: [
        const RouteTemplate(
          id: 'h1',
          name: 'Bukit Sentul',
          category: 'Hiking',
          difficulty: 'Moderate',
          elevGainM: 210,
          points: [LatLng(-6.58, 106.86), LatLng(-6.59, 106.87)],
        ),
      ],
      gymTemplates: [
        const GymTemplate(
          id: 'g1',
          title: 'Push Day',
          durationMinutes: 45,
          exercises: [
            ExerciseCue(
              name: 'Overhead Press',
              sets: 4,
              reps: 8,
              cue: 'Keep ribs down',
            ),
          ],
        ),
      ],
    );

    await storage.save(custom);
    final loaded = await storage.load();

    expect(loaded.runRoutes.single.name, 'Loop Kompleks');
    expect(loaded.runRoutes.single.points.length, 2);
    expect(loaded.hikeRoutes.single.name, 'Bukit Sentul');
    expect(loaded.gymTemplates.single.title, 'Push Day');
    expect(loaded.gymTemplates.single.exercises.single.name, 'Overhead Press');
  });
}
