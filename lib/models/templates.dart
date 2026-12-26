import 'package:latlong2/latlong.dart';

const _distanceCalc = Distance(roundResult: false);

double computeRouteDistanceKm(List<LatLng> points) {
  if (points.length < 2) return 0;
  var meters = 0.0;
  for (var i = 1; i < points.length; i++) {
    meters += _distanceCalc(points[i - 1], points[i]);
  }
  return meters / 1000.0;
}

int estimateDurationMinutes(double distanceKm, {required bool isHiking}) {
  if (distanceKm <= 0) return 0;
  final minsPerKm = isHiking ? 14.0 : 6.0;
  return (distanceKm * minsPerKm).round().clamp(5, 600);
}

class RouteTemplate {
  const RouteTemplate({
    required this.id,
    required this.name,
    required this.category,
    required this.difficulty,
    required this.elevGainM,
    required this.points,
    this.distanceKm = 0,
    this.estimatedMinutes = 0,
    this.elevations = const [],
  });

  final String id;
  final String name;
  final String category; // 'Run' or 'Hiking'
  final String difficulty;
  final int elevGainM;
  final List<LatLng> points;
  final double distanceKm;
  final int estimatedMinutes;
  final List<double> elevations;

  double get effectiveDistanceKm =>
      distanceKm > 0 ? distanceKm : computeRouteDistanceKm(points);

  int get effectiveMinutes => estimatedMinutes > 0
      ? estimatedMinutes
      : estimateDurationMinutes(
          effectiveDistanceKm,
          isHiking: category == 'Hiking',
        );

  String get meta {
    final dist = effectiveDistanceKm.toStringAsFixed(1);
    final mins = effectiveMinutes;
    final durLabel = mins >= 60
        ? '~${mins ~/ 60}h ${mins % 60}m'
        : '~$mins min';
    return '$dist km · +${elevGainM}m elev · $durLabel';
  }

  String get badgeLabel {
    final dist = effectiveDistanceKm.toStringAsFixed(1);
    return category == 'Hiking' && elevGainM > 0
        ? '$name · $dist km · +${elevGainM}m'
        : '$name · $dist km';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'difficulty': difficulty,
      'elevGainM': elevGainM,
      'distanceKm': effectiveDistanceKm,
      'estimatedMinutes': effectiveMinutes,
      'points': points.map((p) => [p.latitude, p.longitude]).toList(),
      'elevations': elevations,
    };
  }

  factory RouteTemplate.fromJson(Map<String, dynamic> json) {
    final rawPoints = (json['points'] as List<dynamic>?) ?? const [];
    final points = <LatLng>[];
    for (final item in rawPoints) {
      if (item is List && item.length >= 2) {
        final lat = (item[0] as num?)?.toDouble();
        final lng = (item[1] as num?)?.toDouble();
        if (lat != null && lng != null) {
          points.add(LatLng(lat, lng));
        }
      }
    }
    final rawElevations = (json['elevations'] as List<dynamic>?) ?? const [];
    final elevations = rawElevations
        .map((e) => (e as num?)?.toDouble())
        .whereType<double>()
        .toList();
    return RouteTemplate(
      id: (json['id'] as String?) ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: (json['name'] as String?) ?? 'Custom Route',
      category: (json['category'] as String?) ?? 'Run',
      difficulty: (json['difficulty'] as String?) ?? 'Flat',
      elevGainM: (json['elevGainM'] as num?)?.toInt() ?? 0,
      points: points,
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0,
      estimatedMinutes: (json['estimatedMinutes'] as num?)?.toInt() ?? 0,
      elevations: elevations,
    );
  }
}

class ExerciseCue {
  const ExerciseCue({
    required this.name,
    required this.sets,
    required this.reps,
    required this.cue,
  });

  final String name;
  final int sets;
  final int reps;
  final String cue;

  String get displayHeader => '$name · $sets×$reps reps';

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'sets': sets,
      'reps': reps,
      'cue': cue,
    };
  }

  factory ExerciseCue.fromJson(Map<String, dynamic> json) {
    return ExerciseCue(
      name: (json['name'] as String?) ?? 'Exercise',
      sets: (json['sets'] as num?)?.toInt() ?? 3,
      reps: (json['reps'] as num?)?.toInt() ?? 10,
      cue: (json['cue'] as String?) ?? '',
    );
  }
}

class GymTemplate {
  const GymTemplate({
    required this.id,
    required this.title,
    required this.durationMinutes,
    required this.exercises,
  });

  final String id;
  final String title;
  final int durationMinutes;
  final List<ExerciseCue> exercises;

  String get durationLabel => '$durationMinutes min';

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'durationMinutes': durationMinutes,
      'exercises': exercises.map((e) => e.toJson()).toList(),
    };
  }

  factory GymTemplate.fromJson(Map<String, dynamic> json) {
    final rawExercises = (json['exercises'] as List<dynamic>?) ?? const [];
    final exercises = <ExerciseCue>[];
    for (final item in rawExercises) {
      if (item is Map<String, dynamic>) {
        exercises.add(ExerciseCue.fromJson(item));
      } else if (item is Map) {
        exercises.add(ExerciseCue.fromJson(Map<String, dynamic>.from(item)));
      }
    }
    return GymTemplate(
      id: (json['id'] as String?) ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: (json['title'] as String?) ?? 'Custom Workout',
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 30,
      exercises: exercises,
    );
  }
}
