import 'package:flutter/material.dart';
import 'package:gerakkuy/models/activity.dart';
import 'package:gerakkuy/pages/active_tracking_page.dart';
import 'package:gerakkuy/theme/app_colors.dart';

class _ExerciseCue {
  const _ExerciseCue({required this.name, required this.cue});

  final String name;
  final String cue;
}

class _GymTemplate {
  const _GymTemplate({
    required this.title,
    required this.duration,
    required this.exercises,
  });

  final String title;
  final String duration;
  final List<_ExerciseCue> exercises;
}

class GymSetupPage extends StatefulWidget {
  const GymSetupPage({super.key});

  @override
  State<GymSetupPage> createState() => _GymSetupPageState();
}

class _GymSetupPageState extends State<GymSetupPage> {
  static const _templates = [
    _GymTemplate(
      title: 'Upper Body Power',
      duration: '45 min',
      exercises: [
        _ExerciseCue(
          name: 'Bench Press · 4×12 reps',
          cue: 'Lower bar to mid-chest, press with controlled tempo.',
        ),
        _ExerciseCue(
          name: 'Incline DB Fly · 3×15 reps',
          cue: 'Keep soft elbow bend and stretch chest at bottom.',
        ),
      ],
    ),
    _GymTemplate(
      title: 'Leg Day Strength',
      duration: '50 min',
      exercises: [
        _ExerciseCue(
          name: 'Back Squat · 4×8 reps',
          cue: 'Brace core, sit hips below parallel, drive through heels.',
        ),
        _ExerciseCue(
          name: 'Romanian Deadlift · 3×10 reps',
          cue: 'Hinge at hips and keep barbell close to shins.',
        ),
      ],
    ),
    _GymTemplate(
      title: 'Core & Mobility',
      duration: '25 min',
      exercises: [
        _ExerciseCue(
          name: 'Hanging Knee Raise · 3×12 reps',
          cue: 'Control momentum and curl pelvis upward at top.',
        ),
      ],
    ),
  ];

  int _selectedIndex = 0;

  Future<void> _startWorkout() async {
    final selected = _templates[_selectedIndex];
    final saved = await Navigator.push<Activity>(
      context,
      MaterialPageRoute(
        builder: (_) => ActiveTrackingPage(
          category: 'Gym',
          routeName: selected.title,
          accentColor: AppColors.accentLime,
          isOutdoor: false,
        ),
      ),
    );
    if (saved != null && mounted) {
      Navigator.pop(context, saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
              child: Row(
                children: [
                  Material(
                    color: AppColors.bgIcon,
                    shape: const CircleBorder(
                      side: BorderSide(color: AppColors.borderCard),
                    ),
                    child: InkWell(
                      onTap: () => Navigator.pop(context),
                      customBorder: const CircleBorder(),
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(Icons.arrow_back_rounded, size: 20),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Gym Templates',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Pick a routine with sets, reps & form cues',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                itemCount: _templates.length,
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (context, index) {
                  final template = _templates[index];
                  final isSelected = index == _selectedIndex;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedIndex = index),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.bgCard,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.accentLime
                              : AppColors.borderCard,
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                template.title,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.runIconBg
                                      : AppColors.bgIcon,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  template.duration,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: isSelected
                                        ? AppColors.accentLime
                                        : AppColors.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          for (var i = 0; i < template.exercises.length; i++) ...[
                            Text(
                              template.exercises[i].name,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              template.exercises[i].cue,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.muted,
                              ),
                            ),
                            if (i < template.exercises.length - 1)
                              const SizedBox(height: 10),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _startWorkout,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accentLime,
                    foregroundColor: AppColors.bgDark,
                    shape: const StadiumBorder(),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  child: const Text('Start Gym Workout'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
