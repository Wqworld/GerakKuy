import 'package:flutter/material.dart';
import 'package:gerakkuy/models/activity.dart';
import 'package:gerakkuy/models/optionsActivity.dart';

const _bgCard = Color(0xFF161918);
const _borderCard = Color(0xFF252A28);
const _accent = Color(0xFFC6FF00);
const _muted = Color(0xFF9AA19D);

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const List<OptionsActivity> _optionActivities = [
    OptionsActivity(
      title: 'Run',
      subtitle: 'Live OpenStreetMap GPS · Pace & route',
      label: 'GPS',
      icon: Icons.directions_run_rounded,
      iconColor: _accent,
      iconBgColor: Color(0xFF26300C),
    ),
    OptionsActivity(
      title: 'Gym',
      subtitle: 'Log exercises, sets, reps & rest timer',
      label: 'Gym',
      icon: Icons.sports_gymnastics_rounded,
      iconColor: _accent,
      iconBgColor: Color(0xFF26300C),
    ),
    OptionsActivity(
      title: 'Hiking',
      subtitle: 'OpenStreetMap trail · Elevation & map',
      label: 'GPS',
      icon: Icons.hiking_rounded,
      iconColor: _accent,
      iconBgColor: Color(0xFF26300C),
    ),
  ];

  String _selectedOption = 'Run';

  final List<Activity> _activities = [
    // Activity(
    //   title: 'Morning Run',
    //   subtitle: '6.2 km · 31:40 · 5:06 /km',
    //   timeLabel: 'Today · 7:15 AM',
    //   icon: Icons.directions_run_rounded,
    //   iconColor: _accent,
    //   iconBgColor: Color(0xFF26300C),
    // ),
    // Activity(
    //   title: 'Upper Body Power',
    //   subtitle: '45 min · 16 sets · 6,420 kg',
    //   timeLabel: 'Yesterday',
    //   icon: Icons.fitness_center_rounded,
    //   iconColor: Colors.white,
    //   iconBgColor: Color(0xFF232726),
    // ),
    // Activity(
    //   title: 'Pine Ridge Trail',
    //   subtitle: '9.8 km · 2h 15m · +410m elev',
    //   timeLabel: 'Sun, Dec 13',
    //   icon: Icons.terrain_rounded,
    //   iconColor: Color(0xFF2EE6A6),
    //   iconBgColor: Color(0xFF182924),
    // ),
  ];

  void _showChooseActivitySheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF101312),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFF3A403D),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Choose Activity',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Select what you want to track today',
                                style: TextStyle(fontSize: 13, color: _muted),
                              ),
                            ],
                          ),
                        ),
                        _HeaderIconButton(
                          icon: Icons.close,
                          onTap: () => Navigator.pop(sheetContext),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    for (final option in _optionActivities) ...[
                      _OptionsActivityCard(
                        option: option,
                        isSelected: option.title == _selectedOption,
                        onTap: () {
                          setSheetState(() {
                            _selectedOption = option.title;
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: () {
                          final selected = _optionActivities.firstWhere(
                            (o) => o.title == _selectedOption,
                          );
                          setState(() {
                            _activities.insert(
                              0,
                              Activity(
                                title: selected.title,
                                subtitle: selected.subtitle,
                                timeLabel: 'Just now',
                                icon: selected.icon,
                                iconColor: selected.iconColor,
                                iconBgColor: selected.iconBgColor,
                              ),
                            );
                          });
                          Navigator.pop(sheetContext);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _accent,
                          foregroundColor: const Color(0xFF0D0F0E),
                          shape: const StadiumBorder(),
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        child: Text('Start $_selectedOption'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Good Afternoon, Waqqir!',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Rabu, 17 Desember 2026',
                              style: TextStyle(fontSize: 13, color: _muted),
                            ),
                          ],
                        ),
                      ),
                      _HeaderIconButton(
                        icon: Icons.calendar_today_rounded,
                        onTap: () {},
                      ),
                      const SizedBox(width: 10),
                      _HeaderIconButton(
                        icon: Icons.notifications_none_rounded,
                        onTap: () {},
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: _bgCard,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: _borderCard),
                    ),
                    child: const Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'This Week',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '5 sessions',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _accent,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _StatItem(value: '18.4 km', label: 'Distance'),
                            _StatItem(value: '3h 40m', label: 'Active Time'),
                            _StatItem(
                              value: '1,840',
                              label: 'Calories',
                              valueColor: _accent,
                            ),
                          ],
                        ),
                        SizedBox(height: 20),
                        _WeeklyChart(),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Recent Activity',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'See all',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _accent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_activities.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: _bgCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _borderCard),
                      ),
                      child: const Text(
                        'Belum ada aktivitas. Tekan Start Activity untuk mulai.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: _muted),
                      ),
                    )
                  else
                    for (final activity in _activities) ...[
                      _ActivityCard(activity: activity),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _showChooseActivitySheet,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: const Color(0xFF0D0F0E),
                    shape: const StadiumBorder(),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  child: const Text('Start Activity'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF1A1E1C),
      shape: const CircleBorder(side: BorderSide(color: _borderCard)),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 20, color: Colors.white),
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.value,
    required this.label,
    this.valueColor = Colors.white,
  });

  final String value;
  final String label;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 12, color: _muted)),
      ],
    );
  }
}

class _WeeklyChart extends StatelessWidget {
  const _WeeklyChart();

  static const _days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _heights = [24.0, 38.0, 12.0, 48.0, 10.0, 10.0, 10.0];
  static const _activeIndex = 3;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(_days.length, (index) {
        final isActive = index == _activeIndex;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 20,
              height: _heights[index],
              decoration: BoxDecoration(
                color: isActive ? _accent : _borderCard,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _days[index],
              style: TextStyle(
                fontSize: 12,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                color: isActive ? _accent : _muted,
              ),
            ),
          ],
        );
      }),
    );
  }
}
class _OptionsActivityCard extends StatelessWidget {
  const _OptionsActivityCard({
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  final OptionsActivity option;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? _accent : _borderCard,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: option.iconBgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(option.icon, color: option.iconColor, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    option.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    option.subtitle,
                    style: const TextStyle(fontSize: 13, color: _muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            if (isSelected)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: option.iconBgColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  option.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: option.iconColor,
                  ),
                ),
              )
            else
              const Icon(Icons.chevron_right_rounded, color: _muted),
          ],
        ),
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.activity});

  final Activity activity;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderCard),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: activity.iconBgColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(activity.icon, color: activity.iconColor, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        activity.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      activity.timeLabel,
                      style: const TextStyle(fontSize: 12, color: _muted),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  activity.subtitle,
                  style: const TextStyle(fontSize: 13, color: _muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
