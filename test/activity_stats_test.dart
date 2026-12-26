import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerakkuy/models/activity.dart';
import 'package:gerakkuy/services/activity_stats.dart';
import 'package:gerakkuy/theme/app_colors.dart';

Activity _makeActivity({
  required String category,
  required DateTime recordedAt,
  double distanceKm = 0,
  int durationSeconds = 0,
  int elevGainM = 0,
  int calories = 0,
}) {
  return Activity(
    title: category,
    subtitle: '',
    timeLabel: '',
    icon: Icons.directions_run_rounded,
    iconColor: AppColors.accentLime,
    iconBgColor: AppColors.runIconBg,
    category: category,
    recordedAt: recordedAt,
    distanceKm: distanceKm,
    durationSeconds: durationSeconds,
    elevGainM: elevGainM,
    calories: calories,
  );
}

void main() {
  test('computeWeeklyStats aggregates only current week Mon-Sun', () {
    // 2026-12-22 is a Tuesday (weekday == 2, index 1).
    final now = DateTime(2026, 12, 22, 14, 0);
    final activities = [
      // Monday of this week (included)
      _makeActivity(
        category: 'Run',
        recordedAt: DateTime(2026, 12, 21, 7, 0),
        distanceKm: 5.0,
        durationSeconds: 1500,
        elevGainM: 30,
        calories: 330,
      ),
      // Tuesday of this week (Gym, included)
      _makeActivity(
        category: 'Gym',
        recordedAt: DateTime(2026, 12, 22, 10, 0),
        distanceKm: 0,
        durationSeconds: 2700,
        elevGainM: 0,
        calories: 290,
      ),
      // Previous Sunday (excluded)
      _makeActivity(
        category: 'Hiking',
        recordedAt: DateTime(2026, 12, 20, 9, 0),
        distanceKm: 10.0,
        durationSeconds: 7200,
        elevGainM: 400,
        calories: 660,
      ),
    ];

    final weekly = computeWeeklyStats(activities, now: now);
    expect(weekly.sessionCount, 2);
    expect(weekly.totalDistanceKm, closeTo(5.0, 0.001));
    expect(weekly.totalDurationSeconds, 4200);
    expect(weekly.totalCalories, 620);
    expect(weekly.todayWeekdayIndex, 1);
    expect(weekly.dailyValues[0], closeTo(5.0, 0.001));
    expect(weekly.dailyValues[1], greaterThan(0));
    expect(weekly.dailyValues[6], 0);
  });

  test('computeOverallStats finds best outdoor pace and elevation total', () {
    final activities = [
      _makeActivity(
        category: 'Run',
        recordedAt: DateTime(2026, 12, 21),
        distanceKm: 5.0,
        durationSeconds: 1500, // 5:00 /km
        elevGainM: 35,
      ),
      _makeActivity(
        category: 'Hiking',
        recordedAt: DateTime(2026, 12, 20),
        distanceKm: 8.0,
        durationSeconds: 4800, // 10:00 /km
        elevGainM: 300,
      ),
      _makeActivity(
        category: 'Gym',
        recordedAt: DateTime(2026, 12, 22),
        distanceKm: 0,
        durationSeconds: 2400,
        elevGainM: 0,
      ),
    ];

    final overall = computeOverallStats(activities);
    expect(overall.totalSessions, 3);
    expect(overall.totalDistanceKm, closeTo(13.0, 0.001));
    expect(overall.totalElevationM, 335);
    expect(overall.bestPaceLabel, '5:00 /km');
    expect(formatActiveTime(3660), '1h 1m');
    expect(formatActiveTime(1500), '25m');
    expect(formatActiveTime(0), '0m');
  });

  test('computeCurrentStreakDays and activeDaysInMonth track consecutive days', () {
    final now = DateTime(2026, 12, 26, 10, 0);
    final activities = [
      _makeActivity(category: 'Run', recordedAt: DateTime(2026, 12, 26, 7, 0)),
      _makeActivity(category: 'Gym', recordedAt: DateTime(2026, 12, 25, 18, 0)),
      _makeActivity(category: 'Run', recordedAt: DateTime(2026, 12, 24, 6, 30)),
      // Gap on Dec 23
      _makeActivity(category: 'Hiking', recordedAt: DateTime(2026, 12, 22, 8, 0)),
      _makeActivity(category: 'Run', recordedAt: DateTime(2026, 11, 30, 8, 0)),
    ];

    expect(computeCurrentStreakDays(activities, now: now), 3);
    expect(
      activeDaysInMonth(activities, 2026, 12),
      equals({22, 24, 25, 26}),
    );

    // If today is not active yet, streak still counts ending yesterday.
    final nextDay = DateTime(2026, 12, 27, 8, 0);
    expect(computeCurrentStreakDays(activities, now: nextDay), 3);

    // After a full missed day, streak resets to 0.
    final twoDaysLater = DateTime(2026, 12, 28, 8, 0);
    expect(computeCurrentStreakDays(activities, now: twoDaysLater), 0);
  });

  test('computePersonalRecords handles empty list safely', () {
    final pr = computePersonalRecords(const [], now: DateTime(2026, 12, 26));
    expect(pr.bestRunPaceLabel, '--:-- /km');
    expect(pr.longestRunKm, 0);
    expect(pr.longestHikeKm, 0);
    expect(pr.highestElevGainM, 0);
    expect(pr.totalDistanceKm, 0);
    expect(pr.totalElevationM, 0);
    expect(pr.totalCalories, 0);
    expect(pr.totalGymSessions, 0);
    expect(pr.currentStreakDays, 0);
  });

  test('computePersonalRecords picks Run-only pace and category maximums', () {
    final now = DateTime(2026, 12, 26, 12, 0);
    final activities = [
      _makeActivity(
        category: 'Run',
        recordedAt: DateTime(2026, 12, 26, 7, 0),
        distanceKm: 5.0,
        durationSeconds: 1500, // 5:00 /km
        elevGainM: 45,
        calories: 330,
      ),
      _makeActivity(
        category: 'Run',
        recordedAt: DateTime(2026, 12, 25, 7, 0),
        distanceKm: 10.0,
        durationSeconds: 3300, // 5:30 /km
        elevGainM: 80,
        calories: 660,
      ),
      _makeActivity(
        category: 'Hiking',
        recordedAt: DateTime(2026, 12, 20, 8, 0),
        distanceKm: 12.5,
        durationSeconds: 3000, // Faster raw ratio than Run, must be ignored for Run pace
        elevGainM: 620,
        calories: 825,
      ),
      _makeActivity(
        category: 'Gym',
        recordedAt: DateTime(2026, 12, 24, 18, 0),
        durationSeconds: 2700,
        calories: 290,
      ),
    ];

    final pr = computePersonalRecords(activities, now: now);
    expect(pr.bestRunPaceLabel, '5:00 /km');
    expect(pr.longestRunKm, closeTo(10.0, 0.001));
    expect(pr.longestHikeKm, closeTo(12.5, 0.001));
    expect(pr.highestElevGainM, 620);
    expect(pr.totalDistanceKm, closeTo(27.5, 0.001));
    expect(pr.totalElevationM, 745);
    expect(pr.totalCalories, 2105);
    expect(pr.totalGymSessions, 1);
    expect(pr.currentStreakDays, 3);
  });
}
