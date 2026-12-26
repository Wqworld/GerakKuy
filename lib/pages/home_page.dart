import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:gerakkuy/models/activity.dart';
import 'package:gerakkuy/models/options_activity.dart';
import 'package:gerakkuy/pages/activity_detail_page.dart';
import 'package:gerakkuy/pages/all_activities_page.dart';
import 'package:gerakkuy/pages/auth_page.dart';
import 'package:gerakkuy/pages/gym_setup_page.dart';
import 'package:gerakkuy/pages/outdoor_setup_page.dart';
import 'package:gerakkuy/pages/profile_page.dart';
import 'package:gerakkuy/services/activity_stats.dart';
import 'package:gerakkuy/services/activity_storage.dart';
import 'package:gerakkuy/services/auth_service.dart';
import 'package:gerakkuy/services/cloud_sync_service.dart';
import 'package:gerakkuy/theme/app_colors.dart';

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
      iconColor: AppColors.accentLime,
      iconBgColor: AppColors.runIconBg,
    ),
    OptionsActivity(
      title: 'Gym',
      subtitle: 'Log exercises, sets, reps & rest timer',
      label: 'Gym',
      icon: Icons.fitness_center_rounded,
      iconColor: Colors.white,
      iconBgColor: AppColors.gymIconBg,
    ),
    OptionsActivity(
      title: 'Hiking',
      subtitle: 'OpenStreetMap trail · Elevation & map',
      label: 'GPS',
      icon: Icons.terrain_rounded,
      iconColor: AppColors.accentMint,
      iconBgColor: AppColors.hikingIconBg,
    ),
  ];

  final _storage = ActivityStorage();
  final _authService = AuthService();
  final _cloudSync = CloudSyncService();
  StreamSubscription<User?>? _authSub;
  User? _user;
  bool _isSyncing = false;
  bool _isAuthBusy = false;
  String? _syncStatusLabel;
  int _currentTab = 0;
  String _selectedOption = 'Run';
  List<Activity> _activities = [];

  @override
  void initState() {
    super.initState();
    _user = _authService.currentUser;
    _authSub = _authService.authStateChanges().listen((user) {
      if (!mounted) return;
      final signedInNow = user != null && user.uid != _user?.uid;
      setState(() {
        _user = user;
        if (user == null) _syncStatusLabel = null;
      });
      if (signedInNow) {
        _syncWithCloud();
      }
    });
    _loadActivities();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  Future<void> _loadActivities() async {
    final loaded = await _storage.load();
    if (!mounted) return;
    setState(() => _activities = loaded);
    if (_user != null) {
      await _syncWithCloud();
    }
  }

  Future<void> _syncWithCloud({bool showFeedback = false}) async {
    final user = _user;
    if (user == null || _isSyncing) return;
    setState(() {
      _isSyncing = true;
      _syncStatusLabel = 'Menyinkronkan data...';
    });
    try {
      final result = await _cloudSync.syncActivities(
        uid: user.uid,
        local: _activities,
        displayName: user.displayName,
        email: user.email,
      );
      if (!mounted) return;
      setState(() {
        _activities = result.activities;
        _syncStatusLabel = (result.uploaded == 0 && result.downloaded == 0)
            ? 'Semua data tersinkron'
            : 'Tersinkron · ↑${result.uploaded} ↓${result.downloaded}';
      });
      await _storage.save(_activities);
      if (showFeedback && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_syncStatusLabel!),
            backgroundColor: AppColors.bgCard,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _syncStatusLabel = 'Gagal sinkronisasi (cek internet/Firestore)';
      });
      if (showFeedback) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal sinkronisasi (cek internet/Firestore)'),
            backgroundColor: AppColors.bgCard,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    if (_isAuthBusy) return;
    setState(() => _isAuthBusy = true);
    try {
      final user = await _authService.signInWithGoogle();
      if (user != null && mounted) {
        setState(() => _user = user);
        await _syncWithCloud(showFeedback: true);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendlyAuthError(e)),
          backgroundColor: AppColors.bgCard,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isAuthBusy = false);
    }
  }

  Future<void> _openAuthPage() async {
    final loggedIn = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AuthPage()),
    );
    if (loggedIn == true && mounted) {
      setState(() => _user = _authService.currentUser);
      await _syncWithCloud(showFeedback: true);
    }
  }

  Future<void> _editDisplayName() async {
    var draft = _user?.displayName ?? '';
    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        title: const Text('Ubah Nama'),
        content: TextFormField(
          initialValue: draft,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Nama panggilan'),
          onChanged: (value) => draft = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal', style: TextStyle(color: AppColors.muted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, draft.trim()),
            child: const Text(
              'Simpan',
              style: TextStyle(color: AppColors.accentLime),
            ),
          ),
        ],
      ),
    );
    if (newName == null || newName.isEmpty || !mounted) return;
    try {
      await _authService.updateDisplayName(newName);
      if (!mounted) return;
      setState(() => _user = _authService.currentUser);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendlyAuthError(e)),
          backgroundColor: AppColors.bgCard,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _confirmSignOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Data aktivitas di HP tetap tersimpan secara lokal.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal', style: TextStyle(color: AppColors.muted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Keluar',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await _authService.signOut();
    if (!mounted) return;
    setState(() {
      _user = null;
      _syncStatusLabel = null;
    });
  }

  String _greetingText() {
    final rawName = _user?.displayName?.trim() ?? '';
    final firstName = rawName.isNotEmpty
        ? rawName.split(RegExp(r'\s+')).first
        : 'Waqqir';
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning, $firstName!';
    if (hour < 17) return 'Good Afternoon, $firstName!';
    return 'Good Evening, $firstName!';
  }

  String _todayLabel() {
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    final now = DateTime.now();
    return '${days[now.weekday - 1]}, ${now.day} ${months[now.month - 1]} ${now.year}';
  }

  Future<void> _openSelectedActivityFlow(String optionTitle) async {
    final Widget destination;
    if (optionTitle == 'Gym') {
      destination = const GymSetupPage();
    } else if (optionTitle == 'Hiking') {
      destination = const OutdoorSetupPage(isHiking: true);
    } else {
      destination = const OutdoorSetupPage(isHiking: false);
    }

    final saved = await Navigator.push<Activity>(
      context,
      MaterialPageRoute(builder: (_) => destination),
    );
    if (saved != null && mounted) {
      setState(() {
        _activities.insert(0, saved);
        _currentTab = 0;
      });
      await _storage.save(_activities);
      final uid = _user?.uid;
      if (uid != null) {
        unawaited(
          _cloudSync.uploadActivity(uid, saved).catchError((_) {}),
        );
      }
    }
  }

  Future<void> _deleteActivity(Activity activity) async {
    setState(() {
      _activities.removeWhere(
        (item) =>
            (activity.id.isNotEmpty && item.id == activity.id) ||
            identical(item, activity),
      );
    });
    await _storage.save(_activities);
    final uid = _user?.uid;
    if (uid != null && activity.id.isNotEmpty) {
      unawaited(
        _cloudSync.deleteActivity(uid, activity.id).catchError((_) {}),
      );
    }
  }

  Future<void> _openActivityDetail(Activity activity) async {
    final deleted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ActivityDetailPage(activity: activity),
      ),
    );
    if (deleted == true && mounted) {
      await _deleteActivity(activity);
    }
  }

  void _openAllActivities() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AllActivitiesPage(
          initialActivities: _activities,
          onDeleteActivity: _deleteActivity,
        ),
      ),
    );
  }

  void _showCalendarSheet() {
    final now = DateTime.now();
    final streak = computeCurrentStreakDays(_activities, now: now);
    final activeDays = activeDaysInMonth(_activities, now.year, now.month);
    final firstWeekdayOffset = DateTime(now.year, now.month, 1).weekday - 1;
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    const dayHeaders = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final totalCells = firstWeekdayOffset + daysInMonth;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgSheet,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Aktivitas Bulan Ini',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${months[now.month - 1]} ${now.year} · ${activeDays.length} hari aktif',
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
                        color: AppColors.runIconBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.accentLime.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        '$streak hari beruntun',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.accentLime,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    for (final d in dayHeaders)
                      SizedBox(
                        width: 32,
                        child: Text(
                          d,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                  ),
                  itemCount: totalCells,
                  itemBuilder: (_, index) {
                    if (index < firstWeekdayOffset) {
                      return const SizedBox.shrink();
                    }
                    final day = index - firstWeekdayOffset + 1;
                    final isActive = activeDays.contains(day);
                    final isToday = day == now.day;
                    return Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isActive
                            ? AppColors.accentLime
                            : AppColors.bgCard,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isToday
                              ? AppColors.accentMint
                              : AppColors.borderCard,
                          width: isToday ? 1.5 : 1,
                        ),
                      ),
                      child: Text(
                        '$day',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: (isActive || isToday)
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: isActive ? AppColors.bgDark : Colors.white,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showNotificationsSheet() {
    final now = DateTime.now();
    final todayActivities = _activities.where((a) {
      final dt = a.recordedAt;
      return dt != null &&
          dt.year == now.year &&
          dt.month == now.month &&
          dt.day == now.day;
    }).length;
    final streak = computeCurrentStreakDays(_activities, now: now);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgSheet,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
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
                const Text(
                  'Ringkasan & Notifikasi',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                _ProfileRow(
                  icon: Icons.today_rounded,
                  label: 'Aktivitas Hari Ini',
                  value: '$todayActivities sesi',
                ),
                const SizedBox(height: 10),
                _ProfileRow(
                  icon: Icons.local_fire_department_rounded,
                  label: 'Streak Saat Ini',
                  value: '$streak hari',
                ),
                const SizedBox(height: 10),
                const _ProfileRow(
                  icon: Icons.notifications_active_outlined,
                  label: 'Live Workout Notif',
                  value: 'Aktif saat tracking',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showChooseActivitySheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgSheet,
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
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.muted,
                                ),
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
                          final chosen = _selectedOption;
                          Navigator.pop(sheetContext);
                          _openSelectedActivityFlow(chosen);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accentLime,
                          foregroundColor: AppColors.bgDark,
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

  Widget _buildWorkoutsTab() {
    final weekly = computeWeeklyStats(_activities);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _greetingText(),
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _todayLabel(),
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _HeaderIconButton(
                    icon: Icons.calendar_today_rounded,
                    onTap: _showCalendarSheet,
                  ),
                  const SizedBox(width: 10),
                  _HeaderIconButton(
                    icon: Icons.notifications_none_rounded,
                    onTap: _showNotificationsSheet,
                  ),
                ],
              ),
              const SizedBox(height: 20),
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'This Week',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${weekly.sessionCount} sessions',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accentLime,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _StatItem(
                          value:
                              '${weekly.totalDistanceKm.toStringAsFixed(1)} km',
                          label: 'Distance',
                        ),
                        _StatItem(
                          value: formatActiveTime(weekly.totalDurationSeconds),
                          label: 'Active Time',
                        ),
                        _StatItem(
                          value: '${weekly.totalCalories}',
                          label: 'Calories',
                          valueColor: AppColors.accentLime,
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _WeeklyChart(
                      dailyValues: weekly.dailyValues,
                      activeIndex: weekly.todayWeekdayIndex,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Recent Activity',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  GestureDetector(
                    onTap: _openAllActivities,
                    child: const Text(
                      'See all',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.accentLime,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_activities.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.bgCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.borderCard),
                  ),
                  child: const Text(
                    'Belum ada aktivitas. Tekan Start Activity untuk mulai.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: AppColors.muted),
                  ),
                )
              else
                for (final activity in _activities.take(5)) ...[
                  _ActivityCard(
                    activity: activity,
                    onTap: () => _openActivityDetail(activity),
                  ),
                  const SizedBox(height: 12),
                ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
          child: SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: _showChooseActivitySheet,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentLime,
                foregroundColor: AppColors.bgDark,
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
    );
  }

  Widget _buildStatsTab() {
    final weekly = computeWeeklyStats(_activities);
    final overall = computeOverallStats(_activities);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Stats',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        const Text(
          'Weekly training overview',
          style: TextStyle(fontSize: 13, color: AppColors.muted),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.bgCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.borderCard),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total Sessions',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    '${overall.totalSessions} logged',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.accentLime,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _WeeklyChart(
                dailyValues: weekly.dailyValues,
                activeIndex: weekly.todayWeekdayIndex,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _MiniStatCard(
                label: 'Best Pace',
                value: overall.bestPaceLabel,
                accent: AppColors.accentLime,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MiniStatCard(
                label: 'Total Elevation',
                value: '+${overall.totalElevationM} m',
                accent: AppColors.accentMint,
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _currentTab,
          children: [
            _buildWorkoutsTab(),
            _buildStatsTab(),
            ProfilePage(
              activities: _activities,
              user: _user,
              isSyncing: _isSyncing,
              isAuthBusy: _isAuthBusy,
              syncStatusLabel: _syncStatusLabel,
              onGoogleSignIn: _signInWithGoogle,
              onOpenAuth: _openAuthPage,
              onSyncNow: () => _syncWithCloud(showFeedback: true),
              onEditName: _editDisplayName,
              onSignOut: _confirmSignOut,
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.borderCard)),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentTab,
          onTap: (index) => setState(() => _currentTab = index),
          backgroundColor: AppColors.bgSheet,
          selectedItemColor: AppColors.accentLime,
          unselectedItemColor: AppColors.muted,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.fitness_center_rounded),
              label: 'Workouts',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart_rounded),
              label: 'Stats',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              label: 'Profile',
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
      color: AppColors.bgIcon,
      shape: const CircleBorder(side: BorderSide(color: AppColors.borderCard)),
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
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
      ],
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  const _MiniStatCard({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: accent,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderCard),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.accentLime),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label, style: const TextStyle(fontSize: 14)),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyChart extends StatelessWidget {
  const _WeeklyChart({required this.dailyValues, required this.activeIndex});

  static const _days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  final List<double> dailyValues;
  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    final maxValue = dailyValues.fold<double>(
      0,
      (prev, value) => value > prev ? value : prev,
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(_days.length, (index) {
        final raw = index < dailyValues.length ? dailyValues[index] : 0.0;
        final height = (maxValue <= 0 || raw <= 0)
            ? 8.0
            : (8.0 + (raw / maxValue) * 40.0).clamp(8.0, 48.0);
        final isActive = index == activeIndex;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 20,
              height: height,
              decoration: BoxDecoration(
                color: isActive ? AppColors.accentLime : AppColors.borderCard,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _days[index],
              style: TextStyle(
                fontSize: 12,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                color: isActive ? AppColors.accentLime : AppColors.muted,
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
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.accentLime : AppColors.borderCard,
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
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            if (isSelected)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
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
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.activity, required this.onTap});

  final Activity activity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.bgCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.borderCard),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: activity.iconBgColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  activity.icon,
                  color: activity.iconColor,
                  size: 24,
                ),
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
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            activity.subtitle,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: AppColors.muted,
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
