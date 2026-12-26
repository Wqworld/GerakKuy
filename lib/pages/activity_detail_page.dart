import 'package:flutter/material.dart';
import 'package:gerakkuy/models/activity.dart';
import 'package:gerakkuy/pages/share_activity_page.dart';
import 'package:gerakkuy/services/activity_stats.dart';
import 'package:gerakkuy/services/gpx_service.dart';
import 'package:gerakkuy/theme/app_colors.dart';
import 'package:gerakkuy/widgets/elevation_profile_chart.dart';
import 'package:gerakkuy/widgets/route_map.dart';

/// Displays full details of a saved [Activity] with Share PNG, Export GPX, and Delete.
/// Pops with `true` when the user confirms deleting this activity.
class ActivityDetailPage extends StatelessWidget {
  const ActivityDetailPage({super.key, required this.activity});

  final Activity activity;

  bool get _isOutdoor => activity.category != 'Gym';

  Color get _accentColor =>
      activity.category == 'Hiking' ? AppColors.accentMint : AppColors.accentLime;

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.borderCard),
        ),
        title: const Text('Hapus aktivitas ini?'),
        content: Text(
          '"${activity.title}" akan dihapus permanen dari riwayat dan statistik.',
          style: const TextStyle(color: AppColors.muted, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Batal',
              style: TextStyle(color: AppColors.muted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Hapus',
              style: TextStyle(
                color: Color(0xFFFF5A5A),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      Navigator.pop(context, true);
    }
  }

  Future<void> _exportGpx(BuildContext context) async {
    try {
      await shareGpxFile(
        name: activity.title,
        category: activity.category,
        points: activity.path,
        elevations: activity.elevations,
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal export GPX: $e'),
          backgroundColor: AppColors.bgCard,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _openShareStudio(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ShareActivityPage(
          title: activity.title,
          category: activity.category,
          distanceLabel: activity.distanceLabel,
          durationLabel: activity.durationLabel.isNotEmpty
              ? activity.durationLabel
              : formatActiveTime(activity.durationSeconds),
          paceLabel: activity.paceLabel,
          path: activity.path,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final durationLabel = activity.durationLabel.isNotEmpty
        ? activity.durationLabel
        : formatActiveTime(activity.durationSeconds);
    final distanceLabel = activity.distanceLabel.isNotEmpty
        ? activity.distanceLabel
        : (_isOutdoor
              ? '${activity.distanceKm.toStringAsFixed(2)} km'
              : 'Gym');
    final paceLabel = activity.paceLabel.isNotEmpty ? activity.paceLabel : '-';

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
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          activity.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          activity.timeLabel,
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
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: activity.iconBgColor,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      activity.category,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: activity.iconColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    onPressed: () => _confirmDelete(context),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: Color(0xFFFF5A5A),
                    ),
                    tooltip: 'Hapus aktivitas',
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_isOutdoor && activity.path.length >= 2) ...[
                      RouteMap(
                        height: 210,
                        accentColor: _accentColor,
                        path: activity.path,
                        fitPath: true,
                      ),
                      if (activity.elevations.length >= 2) ...[
                        const SizedBox(height: 12),
                        ElevationProfileChart(
                          elevations: activity.elevations,
                          accentColor: _accentColor,
                          height: 76,
                        ),
                      ],
                    ] else
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: AppColors.bgCard,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.borderCard),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: activity.iconBgColor,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Icon(
                                activity.icon,
                                color: activity.iconColor,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    activity.title,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    activity.subtitle,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ],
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
                                child: _DetailMetric(
                                  value: distanceLabel,
                                  label: _isOutdoor ? 'Distance' : 'Completed',
                                  valueSize: 24,
                                ),
                              ),
                              Expanded(
                                child: _DetailMetric(
                                  value: durationLabel,
                                  label: 'Moving Time',
                                  valueSize: 24,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _DetailMetric(
                                value: paceLabel,
                                label: _isOutdoor ? 'Avg Pace' : 'Total Reps',
                                valueColor: _accentColor,
                              ),
                              if (_isOutdoor)
                                _DetailMetric(
                                  value: '+${activity.elevGainM} m',
                                  label: 'Elev Gain',
                                ),
                              _DetailMetric(
                                value: '${activity.calories} kcal',
                                label: 'Calories',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Row(
                children: [
                  if (activity.path.length >= 2) ...[
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: OutlinedButton.icon(
                          onPressed: () => _exportGpx(context),
                          icon: const Icon(
                            Icons.file_upload_outlined,
                            size: 19,
                          ),
                          label: const Text('Export GPX'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: AppColors.bgCard,
                            side: const BorderSide(color: AppColors.borderCard),
                            shape: const StadiumBorder(),
                            textStyle: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: () => _openShareStudio(context),
                        icon: const Icon(Icons.share_rounded, size: 19),
                        label: const Text('Share PNG'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accentLime,
                          foregroundColor: AppColors.bgDark,
                          shape: const StadiumBorder(),
                          textStyle: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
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

class _DetailMetric extends StatelessWidget {
  const _DetailMetric({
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
