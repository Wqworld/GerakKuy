import 'package:flutter/material.dart';
import 'package:gerakkuy/models/activity.dart';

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
  bool _sedangAktif = false;

  final List<Activity> _activities = const [
    Activity(
      title: 'Morning Run',
      subtitle: '6.2 km · 31:40 · 5:06 /km',
      timeLabel: 'Today · 7:15 AM',
      icon: Icons.directions_run_rounded,
      iconColor: _accent,
      iconBgColor: Color(0xFF26300C),
    ),
    Activity(
      title: 'Upper Body Power',
      subtitle: '45 min · 16 sets · 6,420 kg',
      timeLabel: 'Yesterday',
      icon: Icons.fitness_center_rounded,
      iconColor: Colors.white,
      iconBgColor: Color(0xFF232726),
    ),
    Activity(
      title: 'Pine Ridge Trail',
      subtitle: '9.8 km · 2h 15m · +410m elev',
      timeLabel: 'Sun, Dec 13',
      icon: Icons.terrain_rounded,
      iconColor: Color(0xFF2EE6A6),
      iconBgColor: Color(0xFF182924),
    ),
  ];

  void _toggleActivity() {
    setState(() {
      _sedangAktif = !_sedangAktif;
    });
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
                  onPressed: _toggleActivity,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _sedangAktif
                        ? const Color(0xFFFF4D4D)
                        : _accent,
                    foregroundColor: _sedangAktif
                        ? Colors.white
                        : const Color(0xFF0D0F0E),
                    shape: const StadiumBorder(),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  child: Text(
                    _sedangAktif ? 'Stop Activity' : 'Start Activity',
                  ),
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: const Color(0xFF1A1E1C),
          shape: BoxShape.circle,
          border: Border.all(color: _borderCard),
        ),
        child: Icon(icon, size: 20, color: Colors.white),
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
                Text(
                  activity.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  activity.subtitle,
                  style: const TextStyle(fontSize: 13, color: _muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            activity.timeLabel,
            style: const TextStyle(fontSize: 12, color: _muted),
          ),
        ],
      ),
    );
  }
}
