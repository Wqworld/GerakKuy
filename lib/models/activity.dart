import 'package:flutter/material.dart';
import 'package:gerakkuy/theme/app_colors.dart';
import 'package:latlong2/latlong.dart';

class Activity {
  const Activity({
    required this.title,
    required this.subtitle,
    required this.timeLabel,
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    this.category = 'Run',
    this.distanceLabel = '',
    this.durationLabel = '',
    this.paceLabel = '',
    this.path = const [],
    this.recordedAt,
    this.distanceKm = 0,
    this.durationSeconds = 0,
    this.elevGainM = 0,
    this.calories = 0,
    this.id = '',
    this.elevations = const [],
  });

  final String id;
  final String title;
  final String subtitle;
  final String timeLabel;
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final String category;
  final String distanceLabel;
  final String durationLabel;
  final String paceLabel;
  final List<LatLng> path;
  final List<double> elevations;
  final DateTime? recordedAt;
  final double distanceKm;
  final int durationSeconds;
  final int elevGainM;
  final int calories;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'subtitle': subtitle,
      'timeLabel': timeLabel,
      'category': category,
      'distanceLabel': distanceLabel,
      'durationLabel': durationLabel,
      'paceLabel': paceLabel,
      'recordedAt': recordedAt?.toIso8601String(),
      'distanceKm': distanceKm,
      'durationSeconds': durationSeconds,
      'elevGainM': elevGainM,
      'calories': calories,
      'path': path.map((p) => [p.latitude, p.longitude]).toList(),
      'elevations': elevations,
    };
  }

  factory Activity.fromJson(Map<String, dynamic> json) {
    final category = (json['category'] as String?) ?? 'Run';
    final rawPath = (json['path'] as List<dynamic>?) ?? const [];
    final path = <LatLng>[];
    for (final item in rawPath) {
      if (item is List && item.length >= 2) {
        final lat = (item[0] as num?)?.toDouble();
        final lng = (item[1] as num?)?.toDouble();
        if (lat != null && lng != null) {
          path.add(LatLng(lat, lng));
        }
      }
    }

    final IconData icon;
    final Color iconColor;
    final Color iconBgColor;
    if (category == 'Gym') {
      icon = Icons.fitness_center_rounded;
      iconColor = Colors.white;
      iconBgColor = AppColors.gymIconBg;
    } else if (category == 'Hiking') {
      icon = Icons.terrain_rounded;
      iconColor = AppColors.accentMint;
      iconBgColor = AppColors.hikingIconBg;
    } else {
      icon = Icons.directions_run_rounded;
      iconColor = AppColors.accentLime;
      iconBgColor = AppColors.runIconBg;
    }

    final rawDate = json['recordedAt'] as String?;
    final rawElevations = (json['elevations'] as List<dynamic>?) ?? const [];
    final elevations = rawElevations
        .map((e) => (e as num?)?.toDouble())
        .whereType<double>()
        .toList();

    return Activity(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? category,
      subtitle: (json['subtitle'] as String?) ?? '',
      timeLabel: (json['timeLabel'] as String?) ?? '',
      icon: icon,
      iconColor: iconColor,
      iconBgColor: iconBgColor,
      category: category,
      distanceLabel: (json['distanceLabel'] as String?) ?? '',
      durationLabel: (json['durationLabel'] as String?) ?? '',
      paceLabel: (json['paceLabel'] as String?) ?? '',
      path: path,
      elevations: elevations,
      recordedAt: rawDate != null ? DateTime.tryParse(rawDate) : null,
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0,
      durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
      elevGainM: (json['elevGainM'] as num?)?.toInt() ?? 0,
      calories: (json['calories'] as num?)?.toInt() ?? 0,
    );
  }
}
