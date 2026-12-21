import 'package:flutter/material.dart';

class OptionsActivity {
  const OptionsActivity({
    required this.title,
    required this.subtitle,
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
  });

  final String title;
  final String subtitle;
  final String label;
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
}
