import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:gerakkuy/models/activity.dart';
import 'package:gerakkuy/models/gym_session.dart';
import 'package:gerakkuy/models/templates.dart';
import 'package:gerakkuy/pages/activity_summary_page.dart';
import 'package:gerakkuy/services/live_notification_service.dart';
import 'package:gerakkuy/services/location_service.dart';
import 'package:gerakkuy/services/motion_rep_detector.dart';
import 'package:gerakkuy/services/track_recorder.dart';
import 'package:gerakkuy/theme/app_colors.dart';
import 'package:gerakkuy/widgets/route_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:sensors_plus/sensors_plus.dart';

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
  final _motionDetector = MotionRepDetector();

  late final List<GymExerciseLog> _gymLogs;
  final Map<String, TextEditingController> _weightControllers = {};

  Timer? _timer;
  Timer? _restTimer;
  Timer? _tempoTimer;
  StreamSubscription<Position>? _posSub;
  StreamSubscription<UserAccelerometerEvent>? _motionSub;

  LatLng? _currentPos;
  String _gpsStatus = 'Mencari GPS...';
  // Wall-clock duration stays accurate even when the screen turns off or app is backgrounded.
  Duration _accumulated = Duration.zero;
  DateTime? _segmentStart;
  bool _isPaused = false;

  // Gym helpers state
  int _restSecondsLeft = 0;
  int? _tempoExerciseIndex;
  int? _motionExerciseIndex;
  MotionSensitivity _motionSensitivity = MotionSensitivity.medium;

  @override
  void initState() {
    super.initState();
    _gymLogs = widget.exercises.map(GymExerciseLog.fromCue).toList();
    _segmentStart = DateTime.now();
    _startTracking();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _restTimer?.cancel();
    _tempoTimer?.cancel();
    _posSub?.cancel();
    _motionSub?.cancel();
    for (final c in _weightControllers.values) {
      c.dispose();
    }
    LiveNotificationService.cancel();
    super.dispose();
  }

  TextEditingController _weightControllerFor(int exIdx, int setIdx) {
    final key = '${exIdx}_$setIdx';
    return _weightControllers.putIfAbsent(key, () => TextEditingController());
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
    } else if (_gymLogs.isNotEmpty) {
      final s = summarizeGymSession(_gymLogs);
      body =
          '$_durationText · ${s.completedSets}/${s.totalSets} sets · ${s.totalReps} reps · ${s.totalVolumeKg.round()} kg';
    } else {
      final kcal = ((_elapsedSeconds / 60) * 6.5).round();
      body = '$_durationText · ${widget.routeName} · $kcal kcal';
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

  void _startRestTimer({int seconds = 60}) {
    _restTimer?.cancel();
    setState(() => _restSecondsLeft = seconds);
    _restTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_restSecondsLeft <= 1) {
        timer.cancel();
        setState(() => _restSecondsLeft = 0);
        HapticFeedback.mediumImpact();
      } else {
        setState(() => _restSecondsLeft--);
      }
    });
  }

  void _skipRestTimer() {
    _restTimer?.cancel();
    setState(() => _restSecondsLeft = 0);
  }

  void _addRestSeconds(int delta) {
    setState(() => _restSecondsLeft += delta);
  }

  int? _activeSetIndexFor(int exIdx) {
    final sets = _gymLogs[exIdx].sets;
    for (var i = 0; i < sets.length; i++) {
      if (!sets[i].completed) return i;
    }
    return null;
  }

  void _stopAssistModes() {
    _tempoTimer?.cancel();
    _tempoTimer = null;
    _motionSub?.cancel();
    _motionSub = null;
    _tempoExerciseIndex = null;
    _motionExerciseIndex = null;
  }

  void _toggleTempoCounter(int exIdx) {
    if (_tempoExerciseIndex == exIdx) {
      setState(_stopAssistModes);
      return;
    }
    final activeSet = _activeSetIndexFor(exIdx);
    if (activeSet == null) return;

    _stopAssistModes();
    setState(() {
      _tempoExerciseIndex = exIdx;
      _gymLogs[exIdx].sets[activeSet].actualReps = 0;
    });

    _tempoTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!mounted || _tempoExerciseIndex != exIdx) {
        timer.cancel();
        return;
      }
      final idx = _activeSetIndexFor(exIdx);
      if (idx == null) {
        setState(_stopAssistModes);
        return;
      }
      setState(() {
        _gymLogs[exIdx].sets[idx].actualReps++;
      });
      HapticFeedback.lightImpact();
    });
  }

  void _toggleMotionCounter(int exIdx) {
    if (_motionExerciseIndex == exIdx) {
      setState(_stopAssistModes);
      return;
    }
    final activeSet = _activeSetIndexFor(exIdx);
    if (activeSet == null) return;

    _stopAssistModes();
    _motionDetector
      ..sensitivity = _motionSensitivity
      ..reset();

    setState(() {
      _motionExerciseIndex = exIdx;
      _gymLogs[exIdx].sets[activeSet].actualReps = 0;
    });

    try {
      _motionSub = userAccelerometerEventStream(
        samplingPeriod: const Duration(milliseconds: 50),
      ).listen(
        (event) {
          if (!mounted || _motionExerciseIndex != exIdx) return;
          final repDone = _motionDetector.processSample(
            event.x,
            event.y,
            event.z,
          );
          if (repDone) {
            final idx = _activeSetIndexFor(exIdx);
            if (idx == null) {
              setState(_stopAssistModes);
              return;
            }
            setState(() {
              _gymLogs[exIdx].sets[idx].actualReps++;
            });
            HapticFeedback.lightImpact();
          }
        },
        onError: (_) {
          if (mounted) setState(_stopAssistModes);
        },
      );
    } catch (_) {
      setState(_stopAssistModes);
    }
  }

  void _setMotionSensitivity(MotionSensitivity value) {
    setState(() {
      _motionSensitivity = value;
      _motionDetector.sensitivity = value;
    });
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
    _stopAssistModes();
    _skipRestTimer();
    if (!_isPaused) {
      _togglePause();
    }
    final gymSummary = summarizeGymSession(_gymLogs);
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
          elevations: List<double>.from(_recorder.altitudes),
          gymCompletedSets: gymSummary.completedSets,
          gymTotalReps: gymSummary.totalReps,
          gymVolumeKg: gymSummary.totalVolumeKg,
        ),
      ),
    );
    if (saved != null && mounted) {
      Navigator.pop(context, saved);
    }
  }

  Widget _buildGymTracker() {
    final summary = summarizeGymSession(_gymLogs);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.routeName,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                '${summary.completedSets}/${summary.totalSets} sets',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.accentLime,
                ),
              ),
            ],
          ),
          if (_motionExerciseIndex != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.vibration_rounded,
                  size: 14,
                  color: AppColors.accentMint,
                ),
                const SizedBox(width: 6),
                const Text(
                  'Sensitivitas:',
                  style: TextStyle(fontSize: 11, color: AppColors.muted),
                ),
                const SizedBox(width: 6),
                for (final s in MotionSensitivity.values) ...[
                  GestureDetector(
                    onTap: () => _setMotionSensitivity(s),
                    child: Container(
                      margin: const EdgeInsets.only(right: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _motionSensitivity == s
                            ? AppColors.hikingIconBg
                            : AppColors.bgIcon,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _motionSensitivity == s
                              ? AppColors.accentMint
                              : AppColors.borderCard,
                        ),
                      ),
                      child: Text(
                        s.name.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: _motionSensitivity == s
                              ? AppColors.accentMint
                              : AppColors.muted,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: 10),
          Expanded(
            child: ListView.separated(
              itemCount: _gymLogs.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, exIdx) {
                final log = _gymLogs[exIdx];
                final tempoActive = _tempoExerciseIndex == exIdx;
                final motionActive = _motionExerciseIndex == exIdx;
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.bgIcon,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: (tempoActive || motionActive)
                          ? AppColors.accentLime
                          : AppColors.borderCard,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              log.cue.name,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          _AssistChip(
                            icon: Icons.timer_outlined,
                            label: tempoActive ? 'Stop' : 'Tempo',
                            active: tempoActive,
                            color: AppColors.accentLime,
                            onTap: () => _toggleTempoCounter(exIdx),
                          ),
                          const SizedBox(width: 6),
                          _AssistChip(
                            icon: Icons.vibration_rounded,
                            label: motionActive ? 'Stop' : 'Motion',
                            active: motionActive,
                            color: AppColors.accentMint,
                            onTap: () => _toggleMotionCounter(exIdx),
                          ),
                        ],
                      ),
                      if (log.cue.cue.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          log.cue.cue,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      for (var sIdx = 0; sIdx < log.sets.length; sIdx++) ...[
                        _SetRow(
                          setNumber: sIdx + 1,
                          entry: log.sets[sIdx],
                          weightController: _weightControllerFor(exIdx, sIdx),
                          onRepsChanged: (delta) {
                            setState(() {
                              final next = log.sets[sIdx].actualReps + delta;
                              log.sets[sIdx].actualReps = next < 0 ? 0 : next;
                            });
                            _pushLiveNotification();
                          },
                          onWeightChanged: (raw) {
                            final parsed =
                                double.tryParse(raw.replaceAll(',', '.')) ?? 0;
                            setState(() {
                              log.sets[sIdx].weightKg = parsed < 0 ? 0 : parsed;
                            });
                            _pushLiveNotification();
                          },
                          onToggleComplete: () {
                            setState(() {
                              final nextDone = !log.sets[sIdx].completed;
                              log.sets[sIdx].completed = nextDone;
                              if (nextDone) {
                                HapticFeedback.selectionClick();
                                if (_tempoExerciseIndex == exIdx ||
                                    _motionExerciseIndex == exIdx) {
                                  _stopAssistModes();
                                }
                                _startRestTimer(seconds: 60);
                              }
                            });
                            _pushLiveNotification();
                          },
                        ),
                        if (sIdx < log.sets.length - 1)
                          const SizedBox(height: 6),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmCancel() async {
    final shouldCancel = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.borderCard),
        ),
        title: const Text('Batalkan Aktivitas?'),
        content: const Text(
          'Progres sesi yang sedang berjalan akan hilang dan tidak disimpan.',
          style: TextStyle(color: AppColors.muted, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Lanjutkan',
              style: TextStyle(
                color: AppColors.accentLime,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Batalkan',
              style: TextStyle(color: Color(0xFFFF5A5A)),
            ),
          ),
        ],
      ),
    );
    if (shouldCancel == true && mounted) {
      _stopAssistModes();
      _skipRestTimer();
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gpsWarning = _gpsStatus == 'GPS Off' || _gpsStatus == 'GPS Error';
    final statusColor = gpsWarning ? Colors.orangeAccent : AppColors.accentMint;
    final gymSummary = summarizeGymSession(_gymLogs);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmCancel();
      },
      child: Scaffold(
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
                    : _gymLogs.isNotEmpty
                    ? _buildGymTracker()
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
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              decoration: const BoxDecoration(
                color: AppColors.bgSheet,
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                border: Border(top: BorderSide(color: AppColors.borderCard)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_restSecondsLeft > 0) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.runIconBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.accentLime.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.hourglass_top_rounded,
                            size: 16,
                            color: AppColors.accentLime,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Rest ${_restSecondsLeft}s',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.accentLime,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () => _addRestSeconds(15),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              '+15s',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: _skipRestTimer,
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Skip',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.accentLime,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  Text(
                    widget.isOutdoor
                        ? '${_distanceKm.toStringAsFixed(2)} km'
                        : _durationText,
                    style: const TextStyle(
                      fontSize: 38,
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
                  const SizedBox(height: 14),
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
                              value: '${gymSummary.totalReps}',
                              label: 'Total Reps',
                              valueColor: AppColors.accentLime,
                            ),
                            _LiveMetric(
                              value: '${gymSummary.totalVolumeKg.round()} kg',
                              label: 'Volume',
                            ),
                            _LiveMetric(
                              value: _isPaused ? 'Paused' : 'Live',
                              label: 'Status',
                            ),
                          ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      _RoundControlButton(
                        icon: Icons.close_rounded,
                        onTap: _confirmCancel,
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
      ),
    );
  }
}

class _AssistChip extends StatelessWidget {
  const _AssistChip({
    required this.icon,
    required this.label,
    required this.active,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active ? color.withValues(alpha: 0.2) : AppColors.bgCard,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: active ? color : AppColors.borderCard),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: active ? color : AppColors.muted),
            const SizedBox(width: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: active ? color : AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SetRow extends StatelessWidget {
  const _SetRow({
    required this.setNumber,
    required this.entry,
    required this.weightController,
    required this.onRepsChanged,
    required this.onWeightChanged,
    required this.onToggleComplete,
  });

  final int setNumber;
  final GymSetEntry entry;
  final TextEditingController weightController;
  final ValueChanged<int> onRepsChanged;
  final ValueChanged<String> onWeightChanged;
  final VoidCallback onToggleComplete;

  @override
  Widget build(BuildContext context) {
    final done = entry.completed;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: done ? AppColors.runIconBg : AppColors.bgCard,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: done ? AppColors.accentLime : AppColors.borderCard,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              'S$setNumber',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: done ? AppColors.accentLime : AppColors.muted,
              ),
            ),
          ),
          _SmallStepButton(
            icon: Icons.remove_rounded,
            onTap: () => onRepsChanged(-1),
          ),
          SizedBox(
            width: 44,
            child: Text(
              '${entry.actualReps} r',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
          _SmallStepButton(
            icon: Icons.add_rounded,
            onTap: () => onRepsChanged(1),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: weightController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: onWeightChanged,
              style: const TextStyle(fontSize: 12),
              decoration: const InputDecoration(
                hintText: 'kg',
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 6,
                ),
                border: OutlineInputBorder(
                  borderSide: BorderSide(color: AppColors.borderCard),
                ),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: AppColors.borderCard),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: onToggleComplete,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Icon(
                done
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 22,
                color: done ? AppColors.accentLime : AppColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SmallStepButton extends StatelessWidget {
  const _SmallStepButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.bgIcon,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 26,
          height: 26,
          child: Icon(icon, size: 15, color: Colors.white),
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
