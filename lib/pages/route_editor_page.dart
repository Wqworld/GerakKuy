import 'package:flutter/material.dart';
import 'package:gerakkuy/models/templates.dart';
import 'package:gerakkuy/theme/app_colors.dart';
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
  final List<LatLng> _points = [];

  late String _difficulty;

  Color get _accent =>
      widget.isHiking ? AppColors.accentMint : AppColors.accentLime;

  List<String> get _difficultyOptions =>
      widget.isHiking ? const ['Easy', 'Moderate', 'Hard'] : const ['Flat', 'Moderate', 'Hard'];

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

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showError('Masukkan nama rute terlebih dahulu.');
      return;
    }
    if (_points.length < 2) {
      _showError('Ketuk peta minimal 2 titik untuk membuat rute.');
      return;
    }

    final distanceKm = computeRouteDistanceKm(_points);
    final elevGainM = int.tryParse(_elevController.text.trim()) ?? 0;
    final template = RouteTemplate(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      category: widget.isHiking ? 'Hiking' : 'Run',
      difficulty: _difficulty,
      elevGainM: elevGainM < 0 ? 0 : elevGainM,
      points: List<LatLng>.from(_points),
      distanceKm: distanceKm,
      estimatedMinutes: estimateDurationMinutes(
        distanceKm,
        isHiking: widget.isHiking,
      ),
    );
    Navigator.pop(context, template);
  }

  void _showError(String message) {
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
    final distKm = computeRouteDistanceKm(_points);
    final estMin = estimateDurationMinutes(distKm, isHiking: widget.isHiking);
    final badge = _points.isEmpty
        ? 'Ketuk peta untuk menambah titik rute'
        : '${_points.length} titik · ${distKm.toStringAsFixed(2)} km · ~$estMin min';

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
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
                    icon: Icons.undo_rounded,
                    onTap: _points.isEmpty
                        ? null
                        : () => setState(() => _points.removeLast()),
                  ),
                  const SizedBox(width: 8),
                  _RoundIconBtn(
                    icon: Icons.delete_sweep_outlined,
                    onTap: _points.isEmpty
                        ? null
                        : () => setState(() => _points.clear()),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: RouteMap(
                  accentColor: _accent,
                  path: List<LatLng>.unmodifiable(_points),
                  current: widget.initialCenter,
                  badgeText: badge,
                  onMapTap: (pt) => setState(() => _points.add(pt)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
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
                    const SizedBox(height: 12),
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
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _save,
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
          width: 42,
          height: 42,
          child: Icon(
            icon,
            size: 20,
            color: onTap == null ? AppColors.muted : Colors.white,
          ),
        ),
      ),
    );
  }
}
