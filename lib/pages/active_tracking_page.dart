import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:gerakkuy/models/activity.dart';
import 'package:gerakkuy/models/templates.dart';
import 'package:gerakkuy/pages/activity_summary_page.dart';
import 'package:gerakkuy/services/live_notification_service.dart';
import 'package:gerakkuy/services/location_service.dart';
import 'package:gerakkuy/services/track_recorder.dart';
import 'package:gerakkuy/theme/app_colors.dart';
import 'package:gerakkuy/widgets/route_map.dart';
import 'package:latlong2/latlong.dart';

class ActiveTrackingPage extends StatefulWidget {
  const ActiveTrackingPage({
    super.key,
    required this.category,
    required this.routeName,
    required this.accentColor,
    required this.isOutdoor,
    this.guidePath = const [],
    this.exercises = const [],
  });

  final String category;
  final String routeName;
  final Color accentColor;
  final bool isOutdoor;
  final List<LatLng> guidePath;
  final List<ExerciseCue> exercises;

  @override
  State<ActiveTrackingPage> createState() => _ActiveTrackingPageState();
}

class _ActiveTrackingPageState extends State<ActiveTrackingPage> {
  final _recorder = TrackRecorder();
  final Set<int> _completedExercises = {};
  Timer? _timer;
  StreamSubscription<Position>? _posSub;

  LatLng? _currentPos;
  String _gpsStatus = 'Mencari GPS...';
  // Wall-clock duration stays accurate even when the screen turns off or app is backgrounded.
  Duration _accumulated = Duration.zero;
  DateTime? _segmentStart;
  bool _isPaused = false;

  @override
  void initState() {
    super.initState();
    _segmentStart = DateTime.now();
    _startTracking();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _posSub?.cancel();
    LiveNotificationService.cancel();
    super.dispose();
  }

  Future<void> _startTracking() async {
    await LiveNotificationService.requestPermission();
    if (!mounted) return;
    _startTimer();
    _pushLiveNotification();
    if (widget.isOutdoor) await _startGps();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_isPaused && mounted) {
        setState(() {});
        _pushLiveNotification();
      }
    });
  }

  int get _elapsedSeconds {
    final running = (!_isPaused && _segmentStart != null)
        ? DateTime.now().difference(_segmentStart!)
        : Duration.zero;
    return (_accumulated + running).inSeconds;
  }

  void _pushLiveNotification() {
    final stateLabel = _isPaused ? 'Paused' : 'Recording';
    final title = 'GerakKuy · $stateLabel ${widget.category}';
    final String body;
    if (widget.isOutdoor) {
      body =
          '$_durationText · ${_distanceKm.toStringAsFixed(2)} km · $_paceText · +$_elevGainM m';
    } else {
      final kcal = ((_elapsedSeconds / 60) * 6.5).round();
      final progress = widget.exercises.isNotEmpty
          ? ' · ${_completedExercises.length}/${widget.exercises.length} done'
          : '';
      body = '$_durationText · ${widget.routeName}$progress · $kcal kcal';
    }
    LiveNotificationService.update(title: title, body: body);
  }

  void _togglePause() {
    setState(() {
      if (_isPaused) {
        _isPaused = false;
        _segmentStart = DateTime.now();
      } else {
        if (_segmentStart != null) {
          _accumulated += DateTime.now().difference(_segmentStart!);
          _segmentStart = null;
        }
        _isPaused = true;
        _recorder.breakSegment();
      }
    });
    _pushLiveNotification();
  }

  Future<void> _startGps() async {
    final ok = await ensureLocationPermission();
    if (!mounted) return;
    if (!ok) {
      setState(() => _gpsStatus = 'GPS Off');
      return;
    }

    setState(() => _gpsStatus = 'GPS Ready');
    _posSub = positionStream(activityLabel: widget.category).listen(
      (pos) {
        if (!mounted) return;
        final point = LatLng(pos.latitude, pos.longitude);
        setState(() {
          _currentPos = point;
          _gpsStatus = pos.accuracy <= TrackRecorder.maxAccuracyM
              ? 'GPS Strong'
              : 'GPS Weak';
          if (!_isPaused) {
            _recorder.add(
              point,
              altitude: pos.altitude,
              accuracy: pos.accuracy,
            );
          }
        });
        _pushLiveNotification();
      },
      onError: (_) {
        if (mounted) setState(() => _gpsStatus = 'GPS Error');
      },
    );
  }

  double get _distanceKm => _recorder.distanceM / 1000.0;

  int get _elevGainM => _recorder.elevGainM.round();

  String get _durationText {
    final total = _elapsedSeconds;
    final m = (total ~/ 60).toString().padLeft(2, '0');
    final s = (total % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String get _paceText {
    if (_distanceKm <= 0.01) return '--:-- /km';
    final secPerKm = (_elapsedSeconds / _distanceKm).round();
    final min = secPerKm ~/ 60;
    final sec = (secPerKm % 60).toString().padLeft(2, '0');
    return '$min:$sec /km';
  }

  Future<void> _finishActivity() async {
    if (!_isPaused) {
      _togglePause();
    }
    final saved = await Navigator.push<Activity>(
      context,
      MaterialPageRoute(
        builder: (_) => ActivitySummaryPage(
          category: widget.category,
          routeName: widget.routeName,
          elapsedSeconds: _elapsedSeconds,
          distanceKm: _distanceKm,
          elevGainM: _elevGainM,
          isOutdoor: widget.isOutdoor,
          path: List<LatLng>.from(_recorder.path),
        ),
      ),
    );
    if (saved != null && mounted) {
      Navigator.pop(context, saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gpsWarning = _gpsStatus == 'GPS Off' || _gpsStatus == 'GPS Error';
    final statusColor = gpsWarning ? Colors.orangeAccent : AppColors.accentMint;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.bgCard,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: AppColors.borderCard),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: _isPaused
                                  ? Colors.orangeAccent
                                  : widget.accentColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${_isPaused ? 'Paused' : 'Recording'} · ${widget.category}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.bgCard,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.borderCard),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          widget.isOutdoor
                              ? (gpsWarning
                                    ? Icons.gps_off_rounded
                                    : Icons.gps_fixed_rounded)
                              : Icons.bolt_rounded,
                          size: 16,
                          color: statusColor,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          widget.isOutdoor ? _gpsStatus : 'Active',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: widget.isOutdoor
                    ? RouteMap(
                        accentColor: widget.accentColor,
                        path: List<LatLng>.unmodifiable(_recorder.path),
                        guidePath: widget.guidePath,
                        current: _currentPos,
                        badgeText: '${widget.routeName} · Live Track',
                      )
                    : widget.exercises.isNotEmpty
                    ? Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.bgCard,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.borderCard),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    widget.routeName,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${_completedExercises.length}/${widget.exercises.length} done',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.accentLime,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Expanded(
                              child: ListView.separated(
                                itemCount: widget.exercises.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (context, i) {
                                  final ex = widget.exercises[i];
                                  final done = _completedExercises.contains(i);
                                  return Material(
                                    color: done
                                        ? AppColors.runIconBg
                                        : AppColors.bgIcon,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      side: BorderSide(
                                        color: done
                                            ? AppColors.accentLime
                                            : AppColors.borderCard,
                                      ),
                                    ),
                                    child: InkWell(
                                      onTap: () {
                                        setState(() {
                                          if (done) {
                                            _completedExercises.remove(i);
                                          } else {
                                            _completedExercises.add(i);
                                          }
                                        });
                                        _pushLiveNotification();
                                      },
                                      borderRadius: BorderRadius.circular(14),
                                      child: Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: Row(
                                          children: [
                                            Icon(
                                              done
                                                  ? Icons.check_circle_rounded
                                                  : Icons
                                                        .radio_button_unchecked_rounded,
                                              color: done
                                                  ? AppColors.accentLime
                                                  : AppColors.muted,
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    ex.displayHeader,
                                                    style: TextStyle(
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      decoration: done
                                                          ? TextDecoration
                                                                .lineThrough
                                                          : null,
                                                    ),
                                                  ),
                                                  if (ex.cue.isNotEmpty) ...[
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      ex.cue,
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                        color: AppColors.muted,
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      )
                    : Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppColors.bgCard,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.borderCard),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.fitness_center_rounded,
                              size: 56,
                              color: AppColors.accentLime,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              widget.routeName,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Stay focused on form & controlled tempo',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
              decoration: const BoxDecoration(
                color: AppColors.bgSheet,
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                border: Border(top: BorderSide(color: AppColors.borderCard)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.isOutdoor
                        ? '${_distanceKm.toStringAsFixed(2)} km'
                        : _durationText,
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    widget.isOutdoor ? 'DISTANCE' : 'ELAPSED TIME',
                    style: const TextStyle(
                      fontSize: 11,
                      letterSpacing: 1.5,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: widget.isOutdoor
                        ? [
                            _LiveMetric(value: _durationText, label: 'Duration'),
                            _LiveMetric(
                              value: _paceText,
                              label: 'Avg Pace',
                              valueColor: widget.accentColor,
                            ),
                            _LiveMetric(
                              value: '+$_elevGainM m',
                              label: 'Elev Gain',
                            ),
                          ]
                        : [
                            _LiveMetric(
                              value: widget.category,
                              label: 'Mode',
                            ),
                            _LiveMetric(
                              value:
                                  '${((_elapsedSeconds / 60) * 6.5).round()} kcal',
                              label: 'Est. Burn',
                              valueColor: AppColors.accentLime,
                            ),
                            _LiveMetric(
                              value: _isPaused ? 'Paused' : 'Live',
                              label: 'Status',
                            ),
                          ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      _RoundControlButton(
                        icon: Icons.close_rounded,
                        onTap: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: SizedBox(
                          height: 54,
                          child: ElevatedButton(
                            onPressed: _togglePause,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.accentLime,
                              foregroundColor: AppColors.bgDark,
                              shape: const StadiumBorder(),
                              textStyle: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            child: Text(_isPaused ? 'Resume' : 'Pause'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      _RoundControlButton(
                        icon: Icons.check_rounded,
                        iconColor: AppColors.accentMint,
                        onTap: _finishActivity,
                      ),
                    ],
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

class _LiveMetric extends StatelessWidget {
  const _LiveMetric({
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
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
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

class _RoundControlButton extends StatelessWidget {
  const _RoundControlButton({
    required this.icon,
    required this.onTap,
    this.iconColor = Colors.white,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color iconColor;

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
          width: 50,
          height: 50,
          child: Icon(icon, color: iconColor, size: 22),
        ),
      ),
    );
  }
}
