import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:gerakkuy/models/activity.dart';
import 'package:gerakkuy/services/activity_stats.dart';
import 'package:gerakkuy/theme/app_colors.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.activities,
    required this.user,
    required this.isSyncing,
    required this.isAuthBusy,
    required this.syncStatusLabel,
    required this.onGoogleSignIn,
    required this.onOpenAuth,
    required this.onSyncNow,
    required this.onEditName,
    required this.onSignOut,
  });

  final List<Activity> activities;
  final User? user;
  final bool isSyncing;
  final bool isAuthBusy;
  final String? syncStatusLabel;
  final VoidCallback onGoogleSignIn;
  final VoidCallback onOpenAuth;
  final VoidCallback onSyncNow;
  final VoidCallback onEditName;
  final VoidCallback onSignOut;

  String _resolvedName() {
    final display = user?.displayName?.trim() ?? '';
    if (display.isNotEmpty) return display;
    final email = user?.email?.trim() ?? '';
    if (email.contains('@')) return email.split('@').first;
    return 'Waqqir';
  }

  @override
  Widget build(BuildContext context) {
    final pr = computePersonalRecords(activities);
    final displayName = _resolvedName();
    final initial = displayName.isNotEmpty ? displayName[0].toUpperCase() : 'W';
    final signedIn = user != null;

    final badgeText = isSyncing
        ? 'Syncing...'
        : (signedIn ? 'Cloud Synced' : 'Mode Offline');
    final badgeColor = isSyncing
        ? AppColors.accentLime
        : (signedIn ? AppColors.accentMint : AppColors.muted);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Profile',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: badgeColor.withValues(alpha: 0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    signedIn
                        ? Icons.cloud_done_outlined
                        : Icons.cloud_off_rounded,
                    size: 14,
                    color: badgeColor,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    badgeText,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: badgeColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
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
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.runIconBg,
                    foregroundImage:
                        (user?.photoURL != null && user!.photoURL!.isNotEmpty)
                        ? NetworkImage(user!.photoURL!)
                        : null,
                    child: Text(
                      initial,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.accentLime,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                displayName,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (signedIn) ...[
                              const SizedBox(width: 4),
                              InkWell(
                                onTap: onEditName,
                                borderRadius: BorderRadius.circular(12),
                                child: const Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(
                                    Icons.edit_outlined,
                                    size: 16,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          signedIn
                              ? (user?.email ?? 'Akun GerakKuy')
                              : 'Mode Offline · Data tersimpan di HP',
                          overflow: TextOverflow.ellipsis,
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
              const SizedBox(height: 16),
              if (!signedIn) ...[
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: isAuthBusy ? null : onGoogleSignIn,
                    icon: isAuthBusy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.bgDark,
                            ),
                          )
                        : const Icon(Icons.account_circle_rounded, size: 20),
                    label: const Text('Masuk dengan Google'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accentLime,
                      foregroundColor: AppColors.bgDark,
                      disabledBackgroundColor: AppColors.borderCard,
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Center(
                  child: TextButton(
                    onPressed: isAuthBusy ? null : onOpenAuth,
                    child: const Text(
                      'Atau masuk dengan Email',
                      style: TextStyle(fontSize: 13, color: AppColors.muted),
                    ),
                  ),
                ),
              ] else
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: ElevatedButton.icon(
                          onPressed: isSyncing ? null : onSyncNow,
                          icon: isSyncing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.bgDark,
                                  ),
                                )
                              : const Icon(Icons.sync_rounded, size: 18),
                          label: const Text('Sync Sekarang'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accentLime,
                            foregroundColor: AppColors.bgDark,
                            disabledBackgroundColor: AppColors.borderCard,
                            shape: const StadiumBorder(),
                            textStyle: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      height: 44,
                      child: OutlinedButton(
                        onPressed: isSyncing ? null : onSignOut,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: AppColors.borderCard),
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                        ),
                        child: const Text('Keluar'),
                      ),
                    ),
                  ],
                ),
              if (syncStatusLabel != null && signedIn) ...[
                const SizedBox(height: 10),
                Text(
                  syncStatusLabel!,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 22),
        const Text(
          'Personal Records',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _RecordCard(
                label: 'Best Run Pace',
                value: pr.bestRunPaceLabel,
                accent: AppColors.accentLime,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _RecordCard(
                label: 'Longest Run',
                value: '${pr.longestRunKm.toStringAsFixed(2)} km',
                accent: AppColors.accentLime,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _RecordCard(
                label: 'Longest Hike',
                value: '${pr.longestHikeKm.toStringAsFixed(2)} km',
                accent: AppColors.accentMint,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _RecordCard(
                label: 'Max Elevation',
                value: '+${pr.highestElevGainM} m',
                accent: AppColors.accentMint,
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        const Text(
          'Ringkasan Sepanjang Waktu',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        _InfoRow(
          icon: Icons.directions_run_rounded,
          label: 'Total Aktivitas',
          value: '${activities.length} sesi · ${pr.totalGymSessions} gym',
        ),
        const SizedBox(height: 10),
        _InfoRow(
          icon: Icons.straighten_rounded,
          label: 'Total Jarak',
          value: '${pr.totalDistanceKm.toStringAsFixed(1)} km',
        ),
        const SizedBox(height: 10),
        _InfoRow(
          icon: Icons.terrain_rounded,
          label: 'Total Elevasi',
          value: '+${pr.totalElevationM} m',
        ),
        const SizedBox(height: 10),
        _InfoRow(
          icon: Icons.local_fire_department_rounded,
          label: 'Streak Saat Ini',
          value: '${pr.currentStreakDays} hari',
        ),
        const SizedBox(height: 10),
        const _InfoRow(
          icon: Icons.map_outlined,
          label: 'Map Provider',
          value: 'OpenStreetMap',
        ),
      ],
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({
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
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: accent,
              ),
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({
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
