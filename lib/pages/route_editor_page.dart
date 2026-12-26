import 'package:flutter/material.dart';
import 'package:gerakkuy/models/templates.dart';
import 'package:gerakkuy/services/elevation_service.dart';
import 'package:gerakkuy/services/gpx_service.dart';
import 'package:gerakkuy/services/routing_service.dart';
import 'package:gerakkuy/theme/app_colors.dart';
import 'package:gerakkuy/widgets/elevation_profile_chart.dart';
import 'package:gerakkuy/widgets/route_map.dart';
import 'package:latlong2/latlong.dart';

class RouteEditorPage extends StatefulWidget {
  const RouteEditorPage({
    super.key,
    required this.isHiking,
    this.initialCenter,
  });

  final bool isHiking;
  final LatLng? initialCenter;

  @override
  State<RouteEditorPage> createState() => _RouteEditorPageState();
}

class _RouteEditorPageState extends State<RouteEditorPage> {
  final _nameController = TextEditingController();
  final _elevController = TextEditingController(text: '0');
  // Each segment is either the first waypoint ([p0]) or a routed/straight leg ([prev, ..., next]).
  final List<List<LatLng>> _segments = [];

  bool _autoRoute = true;
  bool _isRouting = false;
  bool _isFetchingElevation = false;
  ElevationProfile? _elevationProfile;
  late String _difficulty;

  Color get _accent =>
      widget.isHiking ? AppColors.accentMint : AppColors.accentLime;

  List<String> get _difficultyOptions => widget.isHiking
      ? const ['Easy', 'Moderate', 'Hard']
      : const ['Flat', 'Moderate', 'Hard'];

  List<LatLng> get _allPoints {
    final pts = <LatLng>[];
    for (final seg in _segments) {
      for (final p in seg) {
        if (pts.isEmpty || pts.last != p) {
          pts.add(p);
        }
      }
    }
    return pts;
  }

  @override
  void initState() {
    super.initState();
    _difficulty = _difficultyOptions.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _elevController.dispose();
    super.dispose();
  }

  Future<void> _onMapTap(LatLng point) async {
    if (_isRouting) return;

    if (_segments.isEmpty) {
      setState(() => _segments.add([point]));
      return;
    }

    final last = _segments.last.last;
    if (!_autoRoute) {
      setState(() => _segments.add([last, point]));
      await _refreshElevation();
      return;
    }

    setState(() => _isRouting = true);
    final result = await routeFootSegment(last, point);
    if (!mounted) return;
    setState(() {
      _isRouting = false;
      _segments.add(result.points);
    });
    if (!result.snappedToRoad) {
      _showInfo('Offline / jalan tidak ditemukan — memakai garis lurus.');
    }
    await _refreshElevation();
  }

  Future<void> _refreshElevation() async {
    final pts = _allPoints;
    if (pts.length < 2) {
      setState(() {
        _elevationProfile = null;
        _elevController.text = '0';
      });
      return;
    }
    setState(() => _isFetchingElevation = true);
    final profile = await fetchElevationProfile(pts);
    if (!mounted) return;
    // Ignore stale response if points changed while fetching.
    if (pts.length != _allPoints.length) {
      setState(() => _isFetchingElevation = false);
      return;
    }
    setState(() {
      _isFetchingElevation = false;
      _elevationProfile = profile;
      if (profile != null) {
        _elevController.text = '${profile.gainM}';
        _difficulty = _suggestDifficulty(profile.gainM);
      }
    });
  }

  String _suggestDifficulty(int gainM) {
    if (gainM >= 200) return 'Hard';
    if (gainM >= 50) return 'Moderate';
    return widget.isHiking ? 'Easy' : 'Flat';
  }

  void _undo() {
    if (_segments.isEmpty || _isRouting) return;
    setState(() => _segments.removeLast());
    _refreshElevation();
  }

  void _clear() {
    if (_segments.isEmpty || _isRouting) return;
    setState(() {
      _segments.clear();
      _elevationProfile = null;
      _elevController.text = '0';
    });
  }

  Future<void> _exportGpx() async {
    final pts = _allPoints;
    if (pts.length < 2) return;
    final name = _nameController.text.trim().isEmpty
        ? (widget.isHiking ? 'Custom Trail' : 'Custom Run')
        : _nameController.text.trim();
    try {
      await shareGpxFile(
        name: name,
        category: widget.isHiking ? 'Hiking' : 'Run',
        points: pts,
        elevations: _elevationProfile?.elevations ?? const [],
      );
    } catch (e) {
      _showInfo('Gagal export GPX: $e');
    }
  }

  void _save() {
    final name = _nameController.text.trim();
    final pts = _allPoints;
    if (name.isEmpty) {
      _showInfo('Masukkan nama rute terlebih dahulu.');
      return;
    }
    if (pts.length < 2) {
      _showInfo('Ketuk peta minimal 2 titik untuk membuat rute.');
      return;
    }

    final distanceKm = computeRouteDistanceKm(pts);
    final elevGainM = int.tryParse(_elevController.text.trim()) ?? 0;
    final template = RouteTemplate(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      category: widget.isHiking ? 'Hiking' : 'Run',
      difficulty: _difficulty,
      elevGainM: elevGainM < 0 ? 0 : elevGainM,
      points: pts,
      distanceKm: distanceKm,
      estimatedMinutes: estimateDurationMinutes(
        distanceKm,
        isHiking: widget.isHiking,
      ),
      elevations: _elevationProfile?.elevations ?? const [],
    );
    Navigator.pop(context, template);
  }

  void _showInfo(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.bgCard,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pts = _allPoints;
    final distKm = computeRouteDistanceKm(pts);
    final estMin = estimateDurationMinutes(distKm, isHiking: widget.isHiking);
    final badge = _isRouting
        ? 'Mencari jalur jalan kaki OSM...'
        : pts.isEmpty
        ? 'Ketuk peta untuk menambah titik rute'
        : '${pts.length} titik · ${distKm.toStringAsFixed(2)} km · ~$estMin min';

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
              child: Row(
                children: [
                  _RoundIconBtn(
                    icon: Icons.arrow_back_rounded,
                    onTap: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.isHiking ? 'Buat Trail Hiking' : 'Buat Rute Run',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  _RoundIconBtn(
                    icon: Icons.file_upload_outlined,
                    onTap: pts.length < 2 ? null : _exportGpx,
                  ),
                  const SizedBox(width: 8),
                  _RoundIconBtn(
                    icon: Icons.undo_rounded,
                    onTap: _segments.isEmpty || _isRouting ? null : _undo,
                  ),
                  const SizedBox(width: 8),
                  _RoundIconBtn(
                    icon: Icons.delete_sweep_outlined,
                    onTap: _segments.isEmpty || _isRouting ? null : _clear,
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: RouteMap(
                  accentColor: _accent,
                  path: List<LatLng>.unmodifiable(pts),
                  current: widget.initialCenter,
                  badgeText: badge,
                  onMapTap: _onMapTap,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
              decoration: const BoxDecoration(
                color: AppColors.bgSheet,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                border: Border(top: BorderSide(color: AppColors.borderCard)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _ModeToggleChip(
                            icon: Icons.directions_walk_rounded,
                            label: 'Ikuti Jalan (OSM)',
                            selected: _autoRoute,
                            accent: _accent,
                            onTap: () => setState(() => _autoRoute = true),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _ModeToggleChip(
                            icon: Icons.timeline_rounded,
                            label: 'Manual (Garis Lurus)',
                            selected: !_autoRoute,
                            accent: _accent,
                            onTap: () => setState(() => _autoRoute = false),
                          ),
                        ),
                      ],
                    ),
                    if (_isFetchingElevation) ...[
                      const SizedBox(height: 10),
                      const LinearProgressIndicator(
                        minHeight: 2,
                        backgroundColor: AppColors.borderCard,
                        color: AppColors.accentMint,
                      ),
                    ] else if (_elevationProfile != null) ...[
                      const SizedBox(height: 10),
                      ElevationProfileChart(
                        elevations: _elevationProfile!.elevations,
                        accentColor: _accent,
                        height: 56,
                        compact: true,
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: _nameController,
                            decoration: InputDecoration(
                              hintText: widget.isHiking
                                  ? 'Nama trail (mis. Bukit Sentul)'
                                  : 'Nama rute (mis. Loop Senayan)',
                              filled: true,
                              fillColor: AppColors.bgCard,
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: AppColors.borderCard,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: AppColors.borderCard,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 1,
                          child: TextField(
                            controller: _elevController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Elev (m)',
                              filled: true,
                              fillColor: AppColors.bgCard,
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: AppColors.borderCard,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: AppColors.borderCard,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final diff in _difficultyOptions)
                          ChoiceChip(
                            label: Text(diff),
                            selected: _difficulty == diff,
                            onSelected: (_) => setState(() => _difficulty = diff),
                            selectedColor: _accent.withValues(alpha: 0.2),
                            backgroundColor: AppColors.bgCard,
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _difficulty == diff
                                  ? _accent
                                  : AppColors.muted,
                            ),
                            side: BorderSide(
                              color: _difficulty == diff
                                  ? _accent
                                  : AppColors.borderCard,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isRouting ? null : _save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accentLime,
                          foregroundColor: AppColors.bgDark,
                          shape: const StadiumBorder(),
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        child: const Text('Simpan Rute'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeToggleChip extends StatelessWidget {
  const _ModeToggleChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.16) : AppColors.bgCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? accent : AppColors.borderCard,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15,
              color: selected ? accent : AppColors.muted,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: selected ? accent : AppColors.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundIconBtn extends StatelessWidget {
  const _RoundIconBtn({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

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
          width: 40,
          height: 40,
          child: Icon(
            icon,
            size: 19,
            color: onTap == null ? AppColors.muted : Colors.white,
          ),
        ),
      ),
    );
  }
}
