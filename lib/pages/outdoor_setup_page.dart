import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:gerakkuy/models/activity.dart';
import 'package:gerakkuy/models/templates.dart';
import 'package:gerakkuy/pages/active_tracking_page.dart';
import 'package:gerakkuy/pages/route_editor_page.dart';
import 'package:gerakkuy/services/elevation_service.dart';
import 'package:gerakkuy/services/gpx_service.dart';
import 'package:gerakkuy/services/location_service.dart';
import 'package:gerakkuy/services/template_storage.dart';
import 'package:gerakkuy/theme/app_colors.dart';
import 'package:gerakkuy/widgets/elevation_profile_chart.dart';
import 'package:gerakkuy/widgets/route_map.dart';
import 'package:latlong2/latlong.dart';

class OutdoorSetupPage extends StatefulWidget {
  const OutdoorSetupPage({super.key, required this.isHiking});

  final bool isHiking;

  @override
  State<OutdoorSetupPage> createState() => _OutdoorSetupPageState();
}

class _OutdoorSetupPageState extends State<OutdoorSetupPage> {
  final _storage = TemplateStorage();
  final Map<String, List<double>> _elevationCache = {};
  final Set<String> _fetchingElevationIds = {};

  late TemplateBundle _bundle;
  int _selectedIndex = 0; // -1 means Free Run / Free Hike
  bool _locating = true;
  LatLng? _here;

  @override
  void initState() {
    super.initState();
    _bundle = TemplateBundle.defaults();
    _loadTemplates();
    _locate();
  }

  Future<void> _loadTemplates() async {
    final loaded = await _storage.load();
    if (!mounted) return;
    setState(() {
      _bundle = loaded;
      final list = _templates;
      if (list.isEmpty) {
        _selectedIndex = -1;
      } else if (_selectedIndex >= list.length) {
        _selectedIndex = 0;
      }
    });
    _ensureSelectedElevation();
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

  Future<void> _ensureSelectedElevation() async {
    final tpl = _selectedTemplate;
    if (tpl == null || tpl.points.length < 2) return;
    if (tpl.elevations.length >= 2 || _elevationCache.containsKey(tpl.id)) {
      return;
    }
    if (_fetchingElevationIds.contains(tpl.id)) return;
    _fetchingElevationIds.add(tpl.id);

    final profile = await fetchElevationProfile(tpl.points);
    _fetchingElevationIds.remove(tpl.id);
    if (!mounted || profile == null) return;
    setState(() {
      _elevationCache[tpl.id] = profile.elevations;
    });
  }

  List<RouteTemplate> get _templates =>
      widget.isHiking ? _bundle.hikeRoutes : _bundle.runRoutes;

  RouteTemplate? get _selectedTemplate {
    final list = _templates;
    if (_selectedIndex < 0 || _selectedIndex >= list.length) return null;
    return list[_selectedIndex];
  }

  List<double> _elevationsFor(RouteTemplate? tpl) {
    if (tpl == null) return const [];
    if (tpl.elevations.length >= 2) return tpl.elevations;
    return _elevationCache[tpl.id] ?? const [];
  }

  String get _gpsLabel {
    if (_locating) return 'Mencari GPS...';
    if (_here == null) return 'GPS Off · Tap untuk coba lagi';
    return widget.isHiking ? 'OSM Topo · GPS Ready' : 'GPS Ready · OSM';
  }

  Color get _accent =>
      widget.isHiking ? AppColors.accentMint : AppColors.accentLime;

  String get _selectedName {
    final tpl = _selectedTemplate;
    if (tpl == null) {
      return widget.isHiking ? 'Free Hike' : 'Free Run';
    }
    return tpl.name;
  }

  String get _badgeText {
    final tpl = _selectedTemplate;
    if (tpl == null) {
      return widget.isHiking
          ? 'Free Hike · OpenStreetMap'
          : 'Free Run · OpenStreetMap';
    }
    return tpl.badgeLabel;
  }

  Future<void> _createRoute() async {
    final created = await Navigator.push<RouteTemplate>(
      context,
      MaterialPageRoute(
        builder: (_) => RouteEditorPage(
          isHiking: widget.isHiking,
          initialCenter: _here,
        ),
      ),
    );
    if (created == null || !mounted) return;

    setState(() {
      _templates.insert(0, created);
      _selectedIndex = 0;
    });
    await _storage.save(_bundle);
  }

  Future<void> _importGpx() async {
    try {
      // Use FileType.any so Android does not gray out .gpx files.
      final picked = await FilePicker.pickFile(type: FileType.any);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final xmlContent = utf8.decode(bytes, allowMalformed: true);
      final parsed = parseGpxXml(xmlContent);
      if (parsed == null || parsed.points.length < 2) {
        _showMessage('File tidak valid atau berisi kurang dari 2 titik GPX.');
        return;
      }

      var elevations = parsed.elevations;
      if (elevations.length < 2) {
        final fetched = await fetchElevationProfile(parsed.points);
        if (fetched != null) elevations = fetched.elevations;
      }

      final elevSummary = summarizeElevations(elevations);
      final distKm = computeRouteDistanceKm(parsed.points);
      final tpl = RouteTemplate(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: parsed.name,
        category: widget.isHiking ? 'Hiking' : 'Run',
        difficulty: elevSummary.gainM >= 200
            ? 'Hard'
            : (elevSummary.gainM >= 50
                  ? 'Moderate'
                  : (widget.isHiking ? 'Easy' : 'Flat')),
        elevGainM: elevSummary.gainM,
        points: parsed.points,
        distanceKm: distKm,
        estimatedMinutes: estimateDurationMinutes(
          distKm,
          isHiking: widget.isHiking,
        ),
        elevations: elevations,
      );

      if (!mounted) return;
      setState(() {
        _templates.insert(0, tpl);
        _selectedIndex = 0;
      });
      await _storage.save(_bundle);
      _showMessage('GPX "${tpl.name}" berhasil diimpor!');
    } catch (e) {
      _showMessage('Gagal mengimpor GPX: $e');
    }
  }

  Future<void> _exportTemplateGpx(RouteTemplate tpl) async {
    if (tpl.points.length < 2) {
      _showMessage('Template ini belum memiliki koordinat rute.');
      return;
    }
    try {
      await shareGpxFile(
        name: tpl.name,
        category: tpl.category,
        points: tpl.points,
        elevations: _elevationsFor(tpl),
      );
    } catch (e) {
      _showMessage('Gagal export GPX: $e');
    }
  }

  Future<void> _deleteRoute(int index) async {
    setState(() {
      _templates.removeAt(index);
      if (_templates.isEmpty) {
        _selectedIndex = -1;
      } else if (_selectedIndex >= _templates.length) {
        _selectedIndex = _templates.length - 1;
      }
    });
    await _storage.save(_bundle);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.bgCard,
        behavior: SnackBarBehavior.floating,
      ),
    );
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
          guidePath: _selectedTemplate?.points ?? const [],
        ),
      ),
    );
    if (saved != null && mounted) {
      Navigator.pop(context, saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final templates = _templates;
    final selectedTemplate = _selectedTemplate;
    final showTemplatePath =
        selectedTemplate != null && selectedTemplate.points.length >= 2;
    final selectedElevations = _elevationsFor(selectedTemplate);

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
                  path: showTemplatePath ? selectedTemplate.points : const [],
                  fitPath: showTemplatePath,
                  current: _here,
                  badgeText: _badgeText,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
              decoration: const BoxDecoration(
                color: AppColors.bgSheet,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                border: Border(top: BorderSide(color: AppColors.borderCard)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.isHiking
                              ? 'Trail Templates'
                              : 'Route Templates',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: _importGpx,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.bgCard,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.borderCard),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.file_download_outlined,
                                size: 14,
                                color: Colors.white,
                              ),
                              SizedBox(width: 3),
                              Text(
                                'GPX',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: _createRoute,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.bgCard,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.borderCard),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.add_rounded, size: 15, color: _accent),
                              const SizedBox(width: 2),
                              Text(
                                'Rute',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: _accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () => setState(() => _selectedIndex = -1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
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
                            widget.isHiking ? 'Free' : 'Free',
                            style: TextStyle(
                              fontSize: 11,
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
                  if (selectedElevations.length >= 2) ...[
                    const SizedBox(height: 10),
                    ElevationProfileChart(
                      elevations: selectedElevations,
                      accentColor: _accent,
                      height: 44,
                      compact: true,
                    ),
                  ],
                  const SizedBox(height: 10),
                  if (templates.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.bgCard,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.borderCard),
                      ),
                      child: const Text(
                        'Belum ada template rute. Tekan + Rute, impor GPX, atau pakai mode Free.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 152),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: templates.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, i) {
                          final tpl = templates[i];
                          final isSelected = _selectedIndex == i;
                          return GestureDetector(
                            onTap: () {
                              setState(() => _selectedIndex = i);
                              _ensureSelectedElevation();
                            },
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(
                                12,
                                10,
                                4,
                                10,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.bgCard,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isSelected
                                      ? _accent
                                      : AppColors.borderCard,
                                  width: isSelected ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          tpl.name,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          tpl.meta,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? _accent.withValues(alpha: 0.16)
                                          : AppColors.bgIcon,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      tpl.difficulty,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: isSelected
                                            ? _accent
                                            : AppColors.muted,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => _exportTemplateGpx(tpl),
                                    icon: const Icon(
                                      Icons.ios_share_rounded,
                                      size: 16,
                                      color: AppColors.muted,
                                    ),
                                    tooltip: 'Export GPX',
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  IconButton(
                                    onPressed: () => _deleteRoute(i),
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 16,
                                      color: AppColors.muted,
                                    ),
                                    tooltip: 'Hapus rute',
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 12),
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
