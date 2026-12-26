import 'package:flutter/material.dart';
import 'package:gerakkuy/models/activity.dart';
import 'package:gerakkuy/models/templates.dart';
import 'package:gerakkuy/pages/share_activity_page.dart';
import 'package:gerakkuy/services/gpx_service.dart';
import 'package:gerakkuy/services/template_storage.dart';
import 'package:gerakkuy/theme/app_colors.dart';
import 'package:gerakkuy/widgets/elevation_profile_chart.dart';
import 'package:gerakkuy/widgets/route_map.dart';
import 'package:latlong2/latlong.dart';

class ActivitySummaryPage extends StatefulWidget {
  const ActivitySummaryPage({
    super.key,
    required this.category,
    required this.routeName,
    required this.elapsedSeconds,
    required this.distanceKm,
    required this.elevGainM,
    required this.isOutdoor,
    this.path = const [],
    this.elevations = const [],
    this.gymCompletedSets = 0,
    this.gymTotalReps = 0,
    this.gymVolumeKg = 0,
  });

  final String category;
  final String routeName;
  final int elapsedSeconds;
  final double distanceKm;
  final int elevGainM;
  final bool isOutdoor;
  final List<LatLng> path;
  final List<double> elevations;
  final int gymCompletedSets;
  final int gymTotalReps;
  final double gymVolumeKg;

  @override
  State<ActivitySummaryPage> createState() => _ActivitySummaryPageState();
}

class _ActivitySummaryPageState extends State<ActivitySummaryPage> {
  final _templateStorage = TemplateStorage();
  bool _savedAsTemplate = false;

  String get category => widget.category;
  String get routeName => widget.routeName;
  int get elapsedSeconds => widget.elapsedSeconds;
  double get distanceKm => widget.distanceKm;
  int get elevGainM => widget.elevGainM;
  bool get isOutdoor => widget.isOutdoor;
  List<LatLng> get path => widget.path;
  List<double> get elevations => widget.elevations;

  Future<void> _saveRouteAsTemplate() async {
    if (_savedAsTemplate || !isOutdoor || path.length < 2) return;
    final bundle = await _templateStorage.load();
    final isHiking = category == 'Hiking';
    final dist = distanceKm > 0 ? distanceKm : computeRouteDistanceKm(path);
    final tpl = RouteTemplate(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: routeName,
      category: isHiking ? 'Hiking' : 'Run',
      difficulty: elevGainM >= 200
          ? 'Hard'
          : (elevGainM >= 50 ? 'Moderate' : (isHiking ? 'Easy' : 'Flat')),
      elevGainM: elevGainM,
      points: List<LatLng>.from(path),
      distanceKm: dist,
      estimatedMinutes: (elapsedSeconds / 60).round().clamp(5, 600),
      elevations: List<double>.from(elevations),
    );
    if (isHiking) {
      bundle.hikeRoutes.insert(0, tpl);
    } else {
      bundle.runRoutes.insert(0, tpl);
    }
    await _templateStorage.save(bundle);
    if (!mounted) return;
    setState(() => _savedAsTemplate = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Rute disimpan ke daftar template!'),
        backgroundColor: AppColors.bgCard,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _exportGpx() async {
    if (path.length < 2) return;
    try {
      await shareGpxFile(
        name: routeName,
        category: category,
        points: path,
        elevations: elevations,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal export GPX: $e'),
          backgroundColor: AppColors.bgCard,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Color get _accentColor =>
      category == 'Hiking' ? AppColors.accentMint : AppColors.accentLime;

  IconData get _icon {
    if (category == 'Gym') return Icons.fitness_center_rounded;
    if (category == 'Hiking') return Icons.terrain_rounded;
    return Icons.directions_run_rounded;
  }

  Color get _iconColor {
    if (category == 'Gym') return Colors.white;
    if (category == 'Hiking') return AppColors.accentMint;
    return AppColors.accentLime;
  }

  Color get _iconBgColor {
    if (category == 'Gym') return AppColors.gymIconBg;
    if (category == 'Hiking') return AppColors.hikingIconBg;
    return AppColors.runIconBg;
  }

  String _formatDuration(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  String get _paceLabel {
    if (!isOutdoor || distanceKm <= 0.01) return '--:-- /km';
    final secPerKm = (elapsedSeconds / distanceKm).round();
    final min = secPerKm ~/ 60;
    final sec = (secPerKm % 60).toString().padLeft(2, '0');
    return '$min:$sec /km';
  }

  int get _calories {
    if (!isOutdoor) {
      return ((elapsedSeconds / 60) * 6.5).round();
    }
    return (distanceKm * 66).round();
  }

  void _saveAndClose(BuildContext context) {
    final durationStr = _formatDuration(elapsedSeconds);
    final distanceStr = isOutdoor ? '${distanceKm.toStringAsFixed(2)} km' : '';
    final gymSets = widget.gymCompletedSets;
    final gymReps = widget.gymTotalReps;
    final gymVol = widget.gymVolumeKg.round();

    final subtitle = isOutdoor
        ? '$distanceStr · $durationStr · $_paceLabel'
        : gymSets > 0
        ? '$durationStr · $gymSets sets · $gymReps reps · $gymVol kg'
        : '$durationStr · $_calories kcal · Gym session';

    final saved = Activity(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: routeName,
      subtitle: subtitle,
      timeLabel: 'Just now',
      icon: _icon,
      iconColor: _iconColor,
      iconBgColor: _iconBgColor,
      category: category,
      distanceLabel: isOutdoor ? distanceStr : '$gymSets sets',
      durationLabel: durationStr,
      paceLabel: isOutdoor ? _paceLabel : '$gymReps reps',
      path: path,
      elevations: elevations,
      recordedAt: DateTime.now(),
      distanceKm: isOutdoor ? distanceKm : 0,
      durationSeconds: elapsedSeconds,
      elevGainM: isOutdoor ? elevGainM : 0,
      calories: _calories,
    );
    Navigator.pop(context, saved);
  }

  void _openShareStudio(BuildContext context) {
    final durationStr = _formatDuration(elapsedSeconds);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ShareActivityPage(
          title: routeName,
          category: category,
          distanceLabel: isOutdoor
              ? '${distanceKm.toStringAsFixed(2)} km'
              : '${widget.gymCompletedSets} sets',
          durationLabel: durationStr,
          paceLabel: isOutdoor ? _paceLabel : '${widget.gymTotalReps} reps',
          path: path,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final durationStr = _formatDuration(elapsedSeconds);
    final gymSets = widget.gymCompletedSets;
    final gymReps = widget.gymTotalReps;
    final gymVol = widget.gymVolumeKg.round();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Activity Complete',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Today · $routeName',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: _iconBgColor,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            category,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: _iconColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (isOutdoor) ...[
                      RouteMap(
                        height: 200,
                        accentColor: _accentColor,
                        path: path,
                        fitPath: true,
                      ),
                      if (elevations.length >= 2) ...[
                        const SizedBox(height: 12),
                        ElevationProfileChart(
                          elevations: elevations,
                          accentColor: _accentColor,
                          height: 70,
                        ),
                      ],
                    ] else
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppColors.bgCard,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.borderCard),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: AppColors.runIconBg,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(
                                Icons.fitness_center_rounded,
                                color: AppColors.accentLime,
                                size: 28,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              routeName,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              gymSets > 0
                                  ? '$gymSets sets · $gymReps reps completed'
                                  : 'Strength session completed',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.bgCard,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.borderCard),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _SummaryMetric(
                                  value: isOutdoor
                                      ? '${distanceKm.toStringAsFixed(2)} km'
                                      : '$gymSets sets',
                                  label: isOutdoor ? 'Distance' : 'Completed',
                                  valueSize: 26,
                                ),
                              ),
                              Expanded(
                                child: _SummaryMetric(
                                  value: durationStr,
                                  label: 'Moving Time',
                                  valueSize: 26,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _SummaryMetric(
                                value: isOutdoor
                                    ? _paceLabel
                                    : '$gymReps reps',
                                label: isOutdoor ? 'Avg Pace' : 'Total Reps',
                                valueColor: _accentColor,
                              ),
                              _SummaryMetric(
                                value: isOutdoor
                                    ? '+$elevGainM m'
                                    : '$gymVol kg',
                                label: isOutdoor ? 'Elev Gain' : 'Volume',
                              ),
                              _SummaryMetric(
                                value: '$_calories kcal',
                                label: 'Calories',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.bgCard,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.borderCard),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.trending_up_rounded,
                            color: AppColors.accentMint,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              isOutdoor
                                  ? 'Great pace on $routeName · Ready to save'
                                  : 'Consistent strength work · Keep it up!',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isOutdoor && path.length >= 2) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _savedAsTemplate
                                  ? null
                                  : _saveRouteAsTemplate,
                              icon: Icon(
                                _savedAsTemplate
                                    ? Icons.check_rounded
                                    : Icons.bookmark_add_outlined,
                                size: 17,
                              ),
                              label: Text(
                                _savedAsTemplate
                                    ? 'Tersimpan'
                                    : 'Simpan Template',
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _accentColor,
                                side: BorderSide(
                                  color: _accentColor.withValues(alpha: 0.45),
                                ),
                                backgroundColor: AppColors.bgCard,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _exportGpx,
                              icon: const Icon(
                                Icons.file_upload_outlined,
                                size: 17,
                              ),
                              label: const Text('Export GPX'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(
                                  color: AppColors.borderCard,
                                ),
                                backgroundColor: AppColors.bgCard,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 54,
                      child: OutlinedButton.icon(
                        onPressed: () => _openShareStudio(context),
                        icon: const Icon(Icons.share_rounded, size: 20),
                        label: const Text('Share'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: AppColors.bgCard,
                          side: const BorderSide(color: AppColors.borderCard),
                          shape: const StadiumBorder(),
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 54,
                      child: ElevatedButton(
                        onPressed: () => _saveAndClose(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accentLime,
                          foregroundColor: AppColors.bgDark,
                          shape: const StadiumBorder(),
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        child: const Text('Save Activity'),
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

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.value,
    required this.label,
    this.valueSize = 16,
    this.valueColor = Colors.white,
  });

  final String value;
  final String label;
  final double valueSize;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: valueSize,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
      ],
    );
  }
}
