import 'package:flutter/material.dart';
import 'package:gerakkuy/models/activity.dart';
import 'package:gerakkuy/pages/active_tracking_page.dart';
import 'package:gerakkuy/services/location_service.dart';
import 'package:gerakkuy/theme/app_colors.dart';
import 'package:gerakkuy/widgets/route_map.dart';
import 'package:latlong2/latlong.dart';

class _RouteTemplate {
  const _RouteTemplate({
    required this.name,
    required this.meta,
    required this.badgeLabel,
    required this.difficulty,
  });

  final String name;
  final String meta;
  final String badgeLabel;
  final String difficulty;
}

class OutdoorSetupPage extends StatefulWidget {
  const OutdoorSetupPage({super.key, required this.isHiking});

  final bool isHiking;

  @override
  State<OutdoorSetupPage> createState() => _OutdoorSetupPageState();
}

class _OutdoorSetupPageState extends State<OutdoorSetupPage> {
  static const _runTemplates = [
    _RouteTemplate(
      name: 'City Park Loop',
      meta: '5.2 km · +42m elev · ~28 min',
      badgeLabel: 'City Park Loop · 5.2 km',
      difficulty: 'Flat',
    ),
    _RouteTemplate(
      name: 'Riverside Tempo',
      meta: '8.4 km · +95m elev · ~44 min',
      badgeLabel: 'Riverside Tempo · 8.4 km',
      difficulty: 'Moderate',
    ),
  ];

  static const _hikeTemplates = [
    _RouteTemplate(
      name: 'Pine Ridge Trail',
      meta: '9.8 km · +410m elev · ~2h 15m',
      badgeLabel: 'Pine Ridge Trail · 9.8 km · +410m',
      difficulty: 'Hard',
    ),
    _RouteTemplate(
      name: 'Cedar Valley Loop',
      meta: '4.6 km · +165m elev · ~1h 10m',
      badgeLabel: 'Cedar Valley Loop · 4.6 km',
      difficulty: 'Easy',
    ),
  ];

  int _selectedIndex = 0; // -1 means Free Run / Free Hike
  bool _locating = true;
  LatLng? _here;

  @override
  void initState() {
    super.initState();
    _locate();
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    final here = await currentLocation();
    if (!mounted) return;
    setState(() {
      _here = here;
      _locating = false;
    });
  }

  String get _gpsLabel {
    if (_locating) return 'Mencari GPS...';
    if (_here == null) return 'GPS Off · Tap untuk coba lagi';
    return widget.isHiking ? 'OSM Topo · GPS Ready' : 'GPS Ready · OSM';
  }

  List<_RouteTemplate> get _templates =>
      widget.isHiking ? _hikeTemplates : _runTemplates;

  Color get _accent =>
      widget.isHiking ? AppColors.accentMint : AppColors.accentLime;

  String get _selectedName {
    if (_selectedIndex == -1) {
      return widget.isHiking ? 'Free Hike' : 'Free Run';
    }
    return _templates[_selectedIndex].name;
  }

  String get _badgeText {
    if (_selectedIndex == -1) {
      return widget.isHiking
          ? 'Free Hike · OpenStreetMap'
          : 'Free Run · OpenStreetMap';
    }
    return _templates[_selectedIndex].badgeLabel;
  }

  Future<void> _startTracking() async {
    final saved = await Navigator.push<Activity>(
      context,
      MaterialPageRoute(
        builder: (_) => ActiveTrackingPage(
          category: widget.isHiking ? 'Hiking' : 'Run',
          routeName: _selectedName,
          accentColor: _accent,
          isOutdoor: true,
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
                  _CircleAction(
                    icon: Icons.arrow_back_rounded,
                    onTap: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Center(
                      child: GestureDetector(
                        onTap: _locating ? null : _locate,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.bgCard,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.borderCard),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _here == null && !_locating
                                    ? Icons.gps_off_rounded
                                    : Icons.gps_fixed_rounded,
                                size: 16,
                                color: _here == null && !_locating
                                    ? Colors.orangeAccent
                                    : AppColors.accentMint,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _gpsLabel,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  _CircleAction(
                    icon: Icons.my_location_rounded,
                    onTap: _locating ? () {} : _locate,
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: RouteMap(
                  accentColor: _accent,
                  current: _here,
                  badgeText: _badgeText,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              decoration: const BoxDecoration(
                color: AppColors.bgSheet,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                border: Border(top: BorderSide(color: AppColors.borderCard)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        widget.isHiking ? 'Trail Templates' : 'Route Templates',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => setState(() => _selectedIndex = -1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: _selectedIndex == -1
                                ? _accent.withValues(alpha: 0.18)
                                : AppColors.bgCard,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _selectedIndex == -1
                                  ? _accent
                                  : AppColors.borderCard,
                            ),
                          ),
                          child: Text(
                            widget.isHiking ? 'Free Hike' : 'Free Run',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _selectedIndex == -1
                                  ? _accent
                                  : AppColors.muted,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  for (var i = 0; i < _templates.length; i++) ...[
                    GestureDetector(
                      onTap: () => setState(() => _selectedIndex = i),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.bgCard,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _selectedIndex == i
                                ? _accent
                                : AppColors.borderCard,
                            width: _selectedIndex == i ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _templates[i].name,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    _templates[i].meta,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _selectedIndex == i
                                    ? _accent.withValues(alpha: 0.16)
                                    : AppColors.bgIcon,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                _templates[i].difficulty,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: _selectedIndex == i
                                      ? _accent
                                      : AppColors.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _startTracking,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accentLime,
                        foregroundColor: AppColors.bgDark,
                        shape: const StadiumBorder(),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      child: Text(
                        widget.isHiking ? 'Start Hike' : 'Start Run',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.bgIcon,
      shape: const CircleBorder(
        side: BorderSide(color: AppColors.borderCard),
      ),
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
