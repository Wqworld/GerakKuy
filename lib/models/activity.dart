import 'package:flutter/material.dart';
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
  });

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
}
