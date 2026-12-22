import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerakkuy/models/activity.dart';
import 'package:gerakkuy/services/activity_storage.dart';
import 'package:gerakkuy/theme/app_colors.dart';
import 'package:latlong2/latlong.dart';

void main() {
  test('saves and loads activities with GPS path and numeric metrics', () async {
    final tempDir = await Directory.systemTemp.createTemp('gerakkuy_test_');
    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    final storage = ActivityStorage(directoryProvider: () async => tempDir);
    expect(await storage.load(), isEmpty);

    final recordedAt = DateTime(2026, 12, 22, 7, 15);
    final original = [
      Activity(
        title: 'Morning Run',
        subtitle: '5.20 km · 26:00 · 5:00 /km',
        timeLabel: 'Just now',
        icon: Icons.directions_run_rounded,
        iconColor: AppColors.accentLime,
        iconBgColor: AppColors.runIconBg,
        category: 'Run',
        distanceLabel: '5.20 km',
        durationLabel: '26:00',
        paceLabel: '5:00 /km',
        path: const [LatLng(-6.1754, 106.8272), LatLng(-6.1720, 106.8295)],
        recordedAt: recordedAt,
        distanceKm: 5.2,
        durationSeconds: 1560,
        elevGainM: 42,
        calories: 343,
      ),
    ];

    await storage.save(original);
    final loaded = await storage.load();

    expect(loaded.length, 1);
    final item = loaded.first;
    expect(item.title, 'Morning Run');
    expect(item.category, 'Run');
    expect(item.distanceKm, 5.2);
    expect(item.durationSeconds, 1560);
    expect(item.elevGainM, 42);
    expect(item.calories, 343);
    expect(item.recordedAt, recordedAt);
    expect(item.path.length, 2);
    expect(item.path[0].latitude, closeTo(-6.1754, 0.0001));
    expect(item.path[1].longitude, closeTo(106.8295, 0.0001));
  });

  test('returns empty list when stored JSON is corrupted', () async {
    final tempDir = await Directory.systemTemp.createTemp('gerakkuy_corrupt_');
    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    final badFile = File('${tempDir.path}/gerakkuy_activities.json');
    await badFile.writeAsString('{not-valid-json');

    final storage = ActivityStorage(directoryProvider: () async => tempDir);
    expect(await storage.load(), isEmpty);
  });
}
