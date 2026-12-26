import 'package:gerakkuy/models/templates.dart';

class GymSetEntry {
  GymSetEntry({
    required this.targetReps,
    required this.actualReps,
    this.weightKg = 0,
    this.completed = false,
  });

  final int targetReps;
  int actualReps;
  double weightKg;
  bool completed;
}

class GymExerciseLog {
  GymExerciseLog({
    required this.cue,
    required this.sets,
  });

  final ExerciseCue cue;
  final List<GymSetEntry> sets;

  factory GymExerciseLog.fromCue(ExerciseCue cue) {
    final count = cue.sets.clamp(1, 20);
    return GymExerciseLog(
      cue: cue,
      sets: List.generate(
        count,
        (_) => GymSetEntry(
          targetReps: cue.reps,
          actualReps: cue.reps,
        ),
      ),
    );
  }
}

class GymSessionSummary {
  const GymSessionSummary({
    required this.completedSets,
    required this.totalSets,
    required this.totalReps,
    required this.totalVolumeKg,
  });

  final int completedSets;
  final int totalSets;
  final int totalReps;
  final double totalVolumeKg;
}

GymSessionSummary summarizeGymSession(List<GymExerciseLog> logs) {
  var completedSets = 0;
  var totalSets = 0;
  var totalReps = 0;
  var totalVolumeKg = 0.0;

  for (final log in logs) {
    for (final set in log.sets) {
      totalSets++;
      if (set.completed) {
        completedSets++;
        final reps = set.actualReps < 0 ? 0 : set.actualReps;
        totalReps += reps;
        if (set.weightKg > 0) {
          totalVolumeKg += reps * set.weightKg;
        }
      }
    }
  }

  return GymSessionSummary(
    completedSets: completedSets,
    totalSets: totalSets,
    totalReps: totalReps,
    totalVolumeKg: totalVolumeKg,
  );
}

/// Epley 1RM estimate: 0 when weight or reps are non-positive.
double estimateOneRepMax(double weightKg, int reps) {
  if (weightKg <= 0 || reps <= 0) return 0;
  if (reps == 1) return weightKg;
  return weightKg * (1 + reps / 30.0);
}
