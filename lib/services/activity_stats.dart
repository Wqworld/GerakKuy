import 'package:gerakkuy/models/activity.dart';

class WeeklyStats {
  const WeeklyStats({
    required this.sessionCount,
    required this.totalDistanceKm,
    required this.totalDurationSeconds,
    required this.totalCalories,
    required this.dailyValues,
    required this.todayWeekdayIndex,
  });

  final int sessionCount;
  final double totalDistanceKm;
  final int totalDurationSeconds;
  final int totalCalories;

  /// Seven entries indexed 0 (Mon) through 6 (Sun).
  final List<double> dailyValues;
  final int todayWeekdayIndex;
}

class OverallStats {
  const OverallStats({
    required this.totalSessions,
    required this.totalDistanceKm,
    required this.totalElevationM,
    required this.bestPaceLabel,
  });

  final int totalSessions;
  final double totalDistanceKm;
  final int totalElevationM;
  final String bestPaceLabel;
}

WeeklyStats computeWeeklyStats(List<Activity> activities, {DateTime? now}) {
  final ref = now ?? DateTime.now();
  final todayStart = DateTime(ref.year, ref.month, ref.day);
  final weekStart = todayStart.subtract(Duration(days: ref.weekday - 1));
  final weekEnd = weekStart.add(const Duration(days: 7));

  var sessionCount = 0;
  var totalDistanceKm = 0.0;
  var totalDurationSeconds = 0;
  var totalCalories = 0;
  final dailyValues = List<double>.filled(7, 0);

  for (final a in activities) {
    final recorded = a.recordedAt;
    if (recorded == null) continue;
    if (recorded.isBefore(weekStart) || !recorded.isBefore(weekEnd)) continue;

    sessionCount++;
    totalDistanceKm += a.distanceKm;
    totalDurationSeconds += a.durationSeconds;
    totalCalories += a.calories;

    final dayIndex = recorded.weekday - 1;
    // Give non-distance sessions (Gym) a small weight so active days appear on the chart.
    dailyValues[dayIndex] += a.distanceKm > 0
        ? a.distanceKm
        : (a.durationSeconds > 0 ? 0.5 : 0.25);
  }

  return WeeklyStats(
    sessionCount: sessionCount,
    totalDistanceKm: totalDistanceKm,
    totalDurationSeconds: totalDurationSeconds,
    totalCalories: totalCalories,
    dailyValues: dailyValues,
    todayWeekdayIndex: ref.weekday - 1,
  );
}

OverallStats computeOverallStats(List<Activity> activities) {
  var totalDistanceKm = 0.0;
  var totalElevationM = 0;
  double? bestSecPerKm;

  for (final a in activities) {
    totalDistanceKm += a.distanceKm;
    totalElevationM += a.elevGainM;
    if (a.category != 'Gym' && a.distanceKm > 0.05 && a.durationSeconds > 0) {
      final secPerKm = a.durationSeconds / a.distanceKm;
      if (bestSecPerKm == null || secPerKm < bestSecPerKm) {
        bestSecPerKm = secPerKm;
      }
    }
  }

  String bestPaceLabel = '--:-- /km';
  if (bestSecPerKm != null) {
    final rounded = bestSecPerKm.round();
    final min = rounded ~/ 60;
    final sec = (rounded % 60).toString().padLeft(2, '0');
    bestPaceLabel = '$min:$sec /km';
  }

  return OverallStats(
    totalSessions: activities.length,
    totalDistanceKm: totalDistanceKm,
    totalElevationM: totalElevationM,
    bestPaceLabel: bestPaceLabel,
  );
}

String formatActiveTime(int totalSeconds) {
  if (totalSeconds <= 0) return '0m';
  final totalMinutes = totalSeconds ~/ 60;
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  if (hours > 0) return '${hours}h ${minutes}m';
  if (minutes > 0) return '${minutes}m';
  return '${totalSeconds}s';
}

/// Counts consecutive active days ending today (or yesterday if today is not yet active).
int computeCurrentStreakDays(List<Activity> activities, {DateTime? now}) {
  final activeDates = <DateTime>{};
  for (final a in activities) {
    final dt = a.recordedAt;
    if (dt != null) {
      activeDates.add(DateTime(dt.year, dt.month, dt.day));
    }
  }
  if (activeDates.isEmpty) return 0;

  final ref = now ?? DateTime.now();
  var cursor = DateTime(ref.year, ref.month, ref.day);
  if (!activeDates.contains(cursor)) {
    cursor = cursor.subtract(const Duration(days: 1));
    if (!activeDates.contains(cursor)) return 0;
  }

  var streak = 0;
  while (activeDates.contains(cursor)) {
    streak++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return streak;
}

/// Returns day-of-month numbers (1..31) that have at least one recorded activity.
Set<int> activeDaysInMonth(List<Activity> activities, int year, int month) {
  final days = <int>{};
  for (final a in activities) {
    final dt = a.recordedAt;
    if (dt != null && dt.year == year && dt.month == month) {
      days.add(dt.day);
    }
  }
  return days;
}

class PersonalRecords {
  const PersonalRecords({
    required this.bestRunPaceLabel,
    required this.longestRunKm,
    required this.longestHikeKm,
    required this.highestElevGainM,
    required this.totalDistanceKm,
    required this.totalElevationM,
    required this.totalCalories,
    required this.totalGymSessions,
    required this.currentStreakDays,
  });

  final String bestRunPaceLabel;
  final double longestRunKm;
  final double longestHikeKm;
  final int highestElevGainM;
  final double totalDistanceKm;
  final int totalElevationM;
  final int totalCalories;
  final int totalGymSessions;
  final int currentStreakDays;
}

PersonalRecords computePersonalRecords(
  List<Activity> activities, {
  DateTime? now,
}) {
  double? bestRunSecPerKm;
  var longestRunKm = 0.0;
  var longestHikeKm = 0.0;
  var highestElevGainM = 0;
  var totalDistanceKm = 0.0;
  var totalElevationM = 0;
  var totalCalories = 0;
  var totalGymSessions = 0;

  for (final a in activities) {
    totalDistanceKm += a.distanceKm;
    totalElevationM += a.elevGainM;
    totalCalories += a.calories;

    if (a.category == 'Gym') {
      totalGymSessions++;
      continue;
    }

    if (a.elevGainM > highestElevGainM) {
      highestElevGainM = a.elevGainM;
    }

    if (a.category == 'Run') {
      if (a.distanceKm > longestRunKm) longestRunKm = a.distanceKm;
      if (a.distanceKm > 0.05 && a.durationSeconds > 0) {
        final secPerKm = a.durationSeconds / a.distanceKm;
        if (bestRunSecPerKm == null || secPerKm < bestRunSecPerKm) {
          bestRunSecPerKm = secPerKm;
        }
      }
    } else if (a.category == 'Hiking') {
      if (a.distanceKm > longestHikeKm) longestHikeKm = a.distanceKm;
    }
  }

  var bestRunPaceLabel = '--:-- /km';
  if (bestRunSecPerKm != null) {
    final rounded = bestRunSecPerKm.round();
    final min = rounded ~/ 60;
    final sec = (rounded % 60).toString().padLeft(2, '0');
    bestRunPaceLabel = '$min:$sec /km';
  }

  return PersonalRecords(
    bestRunPaceLabel: bestRunPaceLabel,
    longestRunKm: longestRunKm,
    longestHikeKm: longestHikeKm,
    highestElevGainM: highestElevGainM,
    totalDistanceKm: totalDistanceKm,
    totalElevationM: totalElevationM,
    totalCalories: totalCalories,
    totalGymSessions: totalGymSessions,
    currentStreakDays: computeCurrentStreakDays(activities, now: now),
  );
}
