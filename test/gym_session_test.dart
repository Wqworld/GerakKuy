import 'package:flutter_test/flutter_test.dart';
import 'package:gerakkuy/models/gym_session.dart';
import 'package:gerakkuy/models/templates.dart';

void main() {
  test('summarizeGymSession totals completed sets, reps, and volume kg', () {
    final logs = [
      GymExerciseLog(
        cue: const ExerciseCue(name: 'Bench Press', sets: 2, reps: 10, cue: ''),
        sets: [
          GymSetEntry(targetReps: 10, actualReps: 12, weightKg: 60, completed: true),
          GymSetEntry(targetReps: 10, actualReps: 10, weightKg: 60, completed: false),
        ],
      ),
      GymExerciseLog(
        cue: const ExerciseCue(name: 'Push Up', sets: 1, reps: 15, cue: ''),
        sets: [
          GymSetEntry(targetReps: 15, actualReps: 15, weightKg: 0, completed: true),
        ],
      ),
    ];

    final summary = summarizeGymSession(logs);
    expect(summary.totalSets, 3);
    expect(summary.completedSets, 2);
    expect(summary.totalReps, 27);
    expect(summary.totalVolumeKg, closeTo(720.0, 0.001));
  });

  test('estimateOneRepMax applies Epley formula', () {
    expect(estimateOneRepMax(0, 10), 0);
    expect(estimateOneRepMax(100, 1), 100);
    expect(estimateOneRepMax(60, 10), closeTo(80.0, 0.001));
  });
}
