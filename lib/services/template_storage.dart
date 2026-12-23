import 'dart:convert';
import 'dart:io';

import 'package:gerakkuy/models/templates.dart';
import 'package:latlong2/latlong.dart';
import 'package:path_provider/path_provider.dart';

class TemplateBundle {
  TemplateBundle({
    required this.runRoutes,
    required this.hikeRoutes,
    required this.gymTemplates,
  });

  final List<RouteTemplate> runRoutes;
  final List<RouteTemplate> hikeRoutes;
  final List<GymTemplate> gymTemplates;

  factory TemplateBundle.defaults() {
    return TemplateBundle(
      runRoutes: [
        const RouteTemplate(
          id: 'default_run_1',
          name: 'City Park Loop',
          category: 'Run',
          difficulty: 'Flat',
          elevGainM: 42,
          distanceKm: 5.2,
          estimatedMinutes: 28,
          points: [
            LatLng(-6.1754, 106.8272),
            LatLng(-6.1722, 106.8296),
            LatLng(-6.1698, 106.8266),
            LatLng(-6.1714, 106.8225),
            LatLng(-6.1756, 106.8222),
            LatLng(-6.1782, 106.8256),
            LatLng(-6.1754, 106.8272),
          ],
        ),
        const RouteTemplate(
          id: 'default_run_2',
          name: 'Riverside Tempo',
          category: 'Run',
          difficulty: 'Moderate',
          elevGainM: 95,
          distanceKm: 8.4,
          estimatedMinutes: 44,
          points: [
            LatLng(-6.2150, 106.8210),
            LatLng(-6.2100, 106.8240),
            LatLng(-6.2040, 106.8280),
            LatLng(-6.1990, 106.8325),
            LatLng(-6.1945, 106.8360),
          ],
        ),
      ],
      hikeRoutes: [
        const RouteTemplate(
          id: 'default_hike_1',
          name: 'Pine Ridge Trail',
          category: 'Hiking',
          difficulty: 'Hard',
          elevGainM: 410,
          distanceKm: 9.8,
          estimatedMinutes: 135,
          points: [
            LatLng(-6.7055, 106.9420),
            LatLng(-6.7018, 106.9462),
            LatLng(-6.6975, 106.9498),
            LatLng(-6.6932, 106.9515),
            LatLng(-6.6895, 106.9562),
          ],
        ),
        const RouteTemplate(
          id: 'default_hike_2',
          name: 'Cedar Valley Loop',
          category: 'Hiking',
          difficulty: 'Easy',
          elevGainM: 165,
          distanceKm: 4.6,
          estimatedMinutes: 70,
          points: [
            LatLng(-6.6820, 106.9210),
            LatLng(-6.6788, 106.9245),
            LatLng(-6.6765, 106.9282),
            LatLng(-6.6798, 106.9300),
            LatLng(-6.6820, 106.9210),
          ],
        ),
      ],
      gymTemplates: [
        const GymTemplate(
          id: 'default_gym_1',
          title: 'Upper Body Power',
          durationMinutes: 45,
          exercises: [
            ExerciseCue(
              name: 'Bench Press',
              sets: 4,
              reps: 12,
              cue: 'Lower bar to mid-chest, press with controlled tempo.',
            ),
            ExerciseCue(
              name: 'Incline DB Fly',
              sets: 3,
              reps: 15,
              cue: 'Keep soft elbow bend and stretch chest at bottom.',
            ),
          ],
        ),
        const GymTemplate(
          id: 'default_gym_2',
          title: 'Leg Day Strength',
          durationMinutes: 50,
          exercises: [
            ExerciseCue(
              name: 'Back Squat',
              sets: 4,
              reps: 8,
              cue: 'Brace core, sit hips below parallel, drive through heels.',
            ),
            ExerciseCue(
              name: 'Romanian Deadlift',
              sets: 3,
              reps: 10,
              cue: 'Hinge at hips and keep barbell close to shins.',
            ),
          ],
        ),
        const GymTemplate(
          id: 'default_gym_3',
          title: 'Core & Mobility',
          durationMinutes: 25,
          exercises: [
            ExerciseCue(
              name: 'Hanging Knee Raise',
              sets: 3,
              reps: 12,
              cue: 'Control momentum and curl pelvis upward at top.',
            ),
          ],
        ),
      ],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'runRoutes': runRoutes.map((r) => r.toJson()).toList(),
      'hikeRoutes': hikeRoutes.map((r) => r.toJson()).toList(),
      'gymTemplates': gymTemplates.map((g) => g.toJson()).toList(),
    };
  }

  factory TemplateBundle.fromJson(Map<String, dynamic> json) {
    final defaults = TemplateBundle.defaults();

    List<RouteTemplate> parseRoutes(dynamic raw, List<RouteTemplate> fallback) {
      if (raw is! List) return fallback;
      final list = <RouteTemplate>[];
      for (final item in raw) {
        if (item is Map<String, dynamic>) {
          list.add(RouteTemplate.fromJson(item));
        } else if (item is Map) {
          list.add(RouteTemplate.fromJson(Map<String, dynamic>.from(item)));
        }
      }
      return list;
    }

    List<GymTemplate> parseGym(dynamic raw, List<GymTemplate> fallback) {
      if (raw is! List) return fallback;
      final list = <GymTemplate>[];
      for (final item in raw) {
        if (item is Map<String, dynamic>) {
          list.add(GymTemplate.fromJson(item));
        } else if (item is Map) {
          list.add(GymTemplate.fromJson(Map<String, dynamic>.from(item)));
        }
      }
      return list;
    }

    return TemplateBundle(
      runRoutes: parseRoutes(json['runRoutes'], defaults.runRoutes),
      hikeRoutes: parseRoutes(json['hikeRoutes'], defaults.hikeRoutes),
      gymTemplates: parseGym(json['gymTemplates'], defaults.gymTemplates),
    );
  }
}

/// Persists dynamic route and gym templates locally as JSON.
class TemplateStorage {
  TemplateStorage({Future<Directory> Function()? directoryProvider})
    : _directoryProvider = directoryProvider ?? getApplicationDocumentsDirectory;

  static const _fileName = 'gerakkuy_templates.json';

  final Future<Directory> Function() _directoryProvider;

  Future<File> _file() async {
    final dir = await _directoryProvider();
    return File('${dir.path}/$_fileName');
  }

  Future<TemplateBundle> load() async {
    try {
      final file = await _file();
      if (!await file.exists()) return TemplateBundle.defaults();
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return TemplateBundle.defaults();
      return TemplateBundle.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return TemplateBundle.defaults();
    }
  }

  Future<void> save(TemplateBundle bundle) async {
    try {
      final file = await _file();
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(jsonEncode(bundle.toJson()), flush: true);
      await tmp.rename(file.path);
    } catch (_) {
      // Ignore safely when plugin is unavailable (e.g. widget tests).
    }
  }
}
