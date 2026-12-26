import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerakkuy/models/activity.dart';
import 'package:gerakkuy/services/auth_service.dart';
import 'package:gerakkuy/services/cloud_sync_service.dart';
import 'package:gerakkuy/theme/app_colors.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:latlong2/latlong.dart';

Activity _sample({
  String id = 'act_1',
  String title = 'Morning Run',
  String category = 'Run',
  DateTime? recordedAt,
  double distanceKm = 5.2,
  int durationSeconds = 1560,
  int elevGainM = 40,
  int calories = 340,
  List<LatLng> path = const [],
  List<double> elevations = const [],
}) {
  return Activity(
    id: id,
    title: title,
    subtitle: '5.20 km · 26:00 · 5:00 /km',
    timeLabel: 'Today',
    icon: Icons.directions_run_rounded,
    iconColor: AppColors.accentLime,
    iconBgColor: AppColors.runIconBg,
    category: category,
    distanceLabel: '5.20 km',
    durationLabel: '26:00',
    paceLabel: '5:00 /km',
    path: path,
    elevations: elevations,
    recordedAt: recordedAt ?? DateTime(2026, 12, 26, 7, 15),
    distanceKm: distanceKm,
    durationSeconds: durationSeconds,
    elevGainM: elevGainM,
    calories: calories,
  );
}

void main() {
  test('activityToFirestoreMap avoids nested arrays and round-trips cleanly', () {
    final original = _sample(
      id: 'run_42',
      path: const [
        LatLng(-6.1754, 106.8272),
        LatLng(-6.1722, 106.8296),
      ],
      elevations: const [12.5, 18.0],
    );

    final map = activityToFirestoreMap(original);
    final rawPath = map['path'] as List<dynamic>;
    expect(rawPath, hasLength(2));
    for (final entry in rawPath) {
      expect(entry, isA<Map<String, double>>());
      expect(entry, isNot(isA<List>()));
    }

    final restored = activityFromFirestoreMap(map, docId: 'run_42');
    expect(restored.id, 'run_42');
    expect(restored.title, original.title);
    expect(restored.category, original.category);
    expect(restored.distanceKm, closeTo(5.2, 0.001));
    expect(restored.durationSeconds, 1560);
    expect(restored.elevGainM, 40);
    expect(restored.calories, 340);
    expect(restored.elevations, equals([12.5, 18.0]));
    expect(restored.path, hasLength(2));
    expect(restored.path.first.latitude, closeTo(-6.1754, 0.0001));
    expect(restored.path.last.longitude, closeTo(106.8296, 0.0001));
  });

  test('activityFromFirestoreMap accepts legacy List<List> path and docId fallback', () {
    final restored = activityFromFirestoreMap(
      {
        'title': 'Legacy Hike',
        'category': 'Hiking',
        'path': [
          [-6.7, 106.9],
          [-6.69, 106.91],
        ],
      },
      docId: 'doc_legacy',
    );
    expect(restored.id, 'doc_legacy');
    expect(restored.category, 'Hiking');
    expect(restored.path, hasLength(2));
    expect(restored.path.first.latitude, closeTo(-6.7, 0.0001));
  });

  test('downsamplePathForCloud caps large tracks and keeps endpoints', () {
    final points = List<LatLng>.generate(
      3200,
      (i) => LatLng(-6.0 + i * 0.0001, 106.0 + i * 0.0001),
    );
    final sampled = downsamplePathForCloud(points, maxPoints: 1500);
    expect(sampled, hasLength(1500));
    expect(sampled.first, points.first);
    expect(sampled.last, points.last);
  });

  test('mergeActivities deduplicates IDs, handles legacy IDs, and sorts newest first', () {
    final legacyTime = DateTime(2026, 12, 20, 8, 0);
    final legacyLocal = _sample(id: '', title: 'Old Run', recordedAt: legacyTime);
    final legacyRemote = _sample(id: '', title: 'Old Run', recordedAt: legacyTime);
    final newer = _sample(id: 'new_1', title: 'Today Run', recordedAt: DateTime(2026, 12, 26, 8, 0));
    final middle = _sample(id: 'mid_1', title: 'Mid Hike', category: 'Hiking', recordedAt: DateTime(2026, 12, 23, 8, 0));

    final merged = mergeActivities(
      [legacyLocal, middle],
      [legacyRemote, newer, middle],
    );
    expect(merged, hasLength(3));
    expect(merged.map((a) => a.title).toList(), ['Today Run', 'Mid Hike', 'Old Run']);
  });

  test('friendlyAuthError maps known FirebaseAuthException codes to Indonesian', () {
    expect(
      friendlyAuthError(FirebaseAuthException(code: 'invalid-email')),
      'Format email tidak valid.',
    );
    expect(
      friendlyAuthError(FirebaseAuthException(code: 'wrong-password')),
      'Email atau kata sandi salah.',
    );
    expect(
      friendlyAuthError(FirebaseAuthException(code: 'email-already-in-use')),
      'Email ini sudah terdaftar. Silakan masuk.',
    );
    expect(
      friendlyAuthError(FirebaseAuthException(code: 'weak-password')),
      'Kata sandi terlalu lemah (minimal 6 karakter).',
    );
    expect(
      friendlyAuthError(FirebaseAuthException(code: 'network-request-failed')),
      'Tidak ada koneksi internet. Coba lagi nanti.',
    );
    expect(
      friendlyAuthError(
        const GoogleSignInException(code: GoogleSignInExceptionCode.canceled),
      ),
      'Login Google dibatalkan.',
    );
    expect(
      friendlyAuthError(
        const GoogleSignInException(
          code: GoogleSignInExceptionCode.clientConfigurationError,
        ),
      ),
      'Konfigurasi Google Sign-In belum lengkap. Pastikan SHA-1 & provider Google sudah aktif di Firebase Console.',
    );
  });
}
