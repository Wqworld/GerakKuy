import 'dart:convert';
import 'dart:io';

import 'package:gerakkuy/models/activity.dart';
import 'package:path_provider/path_provider.dart';

/// Persists recorded activities (including GPS route paths) as local JSON.
class ActivityStorage {
  ActivityStorage({Future<Directory> Function()? directoryProvider})
    : _directoryProvider = directoryProvider ?? getApplicationDocumentsDirectory;

  static const _fileName = 'gerakkuy_activities.json';

  final Future<Directory> Function() _directoryProvider;

  Future<File> _file() async {
    final dir = await _directoryProvider();
    return File('${dir.path}/$_fileName');
  }

  /// Returns an empty list if no file exists yet, JSON is invalid, or the
  /// platform plugin is unavailable (e.g. widget tests).
  Future<List<Activity>> load() async {
    try {
      final file = await _file();
      if (!await file.exists()) return [];
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final activities = <Activity>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          activities.add(Activity.fromJson(item));
        } else if (item is Map) {
          activities.add(Activity.fromJson(Map<String, dynamic>.from(item)));
        }
      }
      return activities;
    } catch (_) {
      return [];
    }
  }

  /// Writes via a temp file + rename so crashes cannot corrupt saved history.
  Future<void> save(List<Activity> activities) async {
    try {
      final file = await _file();
      final tmp = File('${file.path}.tmp');
      final encoded = jsonEncode(activities.map((a) => a.toJson()).toList());
      await tmp.writeAsString(encoded, flush: true);
      await tmp.rename(file.path);
    } catch (_) {
      // Ignore safely when plugin is unavailable (e.g. widget tests).
    }
  }
}
