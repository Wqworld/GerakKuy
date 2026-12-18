import 'package:flutter/material.dart';

class Activity {
  const Activity({
    required this.title,
    required this.subtitle,
    required this.timeLabel,
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
  });

  final String title;
  final String subtitle;
  final String timeLabel;
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
}
