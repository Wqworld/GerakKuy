import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:gerakkuy/theme/app_colors.dart';
import 'package:gerakkuy/widgets/route_overlay_painter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

enum ShareLayoutPreset { minimalBottom, centeredRoute, statsOnly }

class ShareActivityPage extends StatefulWidget {
  const ShareActivityPage({
    super.key,
    required this.title,
    required this.category,
    required this.distanceLabel,
    required this.durationLabel,
    required this.paceLabel,
    this.path = const [],
  });

  final String title;
  final String category;
  final String distanceLabel;
  final String durationLabel;
  final String paceLabel;
  final List<LatLng> path;

  @override
  State<ShareActivityPage> createState() => _ShareActivityPageState();
}

class _ShareActivityPageState extends State<ShareActivityPage> {
  static const _electricLime = Color(0xFFC8FF32);
  static const _pureWhite = Colors.white;

  final _boundaryKey = GlobalKey();
  final _picker = ImagePicker();

  bool _isTransparentMode = false;
  ShareLayoutPreset _preset = ShareLayoutPreset.minimalBottom;
  Color _routeColor = _electricLime;
  File? _photoFile;
  bool _isExporting = false;

  Future<void> _pickPhoto() async {
    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery);
      if (picked != null && mounted) {
        setState(() {
          _photoFile = File(picked.path);
          _isTransparentMode = false;
        });
      }
    } catch (e) {
      _showMessage('Gagal membuka galeri: $e');
    }
  }

  Future<Uint8List?> _capturePngBytes() async {
    try {
      final renderObject = _boundaryKey.currentContext?.findRenderObject();
      if (renderObject is! RenderRepaintBoundary) return null;
      final image = await renderObject.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return byteData?.buffer.asUint8List();
    } catch (e) {
      _showMessage('Gagal membuat gambar PNG: $e');
      return null;
    }
  }

  Future<void> _savePngToGallery() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final bytes = await _capturePngBytes();
      if (bytes == null) return;
      final safeName = widget.title
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '_');
      await Gal.putImageBytes(
        bytes,
        name: 'gerakkuy_${safeName}_${DateTime.now().millisecondsSinceEpoch}',
      );
      _showMessage('PNG berhasil disimpan ke galeri!');
    } on GalException catch (e) {
      _showMessage('Izin/penyimpanan galeri gagal: ${e.type.name}');
    } catch (e) {
      _showMessage('Gagal menyimpan PNG: $e');
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _sharePng() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final bytes = await _capturePngBytes();
      if (bytes == null) return;
      final tempDir = await getTemporaryDirectory();
      final file = File(
        '${tempDir.path}/gerakkuy_share_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          text: '${widget.title} · ${_summaryLine()} #GerakKuy',
        ),
      );
    } catch (e) {
      _showMessage('Gagal membagikan PNG: $e');
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  String _summaryLine() {
    final parts = [
      widget.distanceLabel,
      widget.durationLabel,
      widget.paceLabel,
    ].where((s) => s.trim().isNotEmpty).toList();
    return parts.join(' · ');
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

  Widget _buildStatsRow({required bool centered}) {
    final items = <(String, String)>[
      if (widget.distanceLabel.isNotEmpty) ('DISTANCE', widget.distanceLabel),
      if (widget.durationLabel.isNotEmpty) ('TIME', widget.durationLabel),
      if (widget.paceLabel.isNotEmpty) ('PACE', widget.paceLabel),
    ];

    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: centered
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: [
                Text(
                  items[i].$1,
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.72),
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: centered
                      ? Alignment.center
                      : Alignment.centerLeft,
                  child: Text(
                    items[i].$2,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildWatermark() {
    return Text(
      'GERAKKUY',
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 2.4,
        color: _routeColor,
      ),
    );
  }

  Widget _buildOverlayContent() {
    switch (_preset) {
      case ShareLayoutPreset.minimalBottom:
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildWatermark(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Text(
                      widget.category.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              SizedBox(
                height: 110,
                width: 150,
                child: CustomPaint(
                  painter: RouteOverlayPainter(
                    points: widget.path,
                    lineColor: _routeColor,
                    strokeWidth: 4,
                    padding: 10,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 10),
              _buildStatsRow(centered: false),
            ],
          ),
        );

      case ShareLayoutPreset.centeredRoute:
        return Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              _buildWatermark(),
              const SizedBox(height: 6),
              Text(
                widget.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: SizedBox.expand(
                    child: CustomPaint(
                      painter: RouteOverlayPainter(
                        points: widget.path,
                        lineColor: _routeColor,
                        strokeWidth: 5,
                        padding: 20,
                      ),
                    ),
                  ),
                ),
              ),
              _buildStatsRow(centered: true),
            ],
          ),
        );

      case ShareLayoutPreset.statsOnly:
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _buildWatermark(),
              const SizedBox(height: 8),
              Text(
                widget.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.category.toUpperCase(),
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.8,
                  color: Colors.white.withValues(alpha: 0.72),
                ),
              ),
              const SizedBox(height: 20),
              _buildStatsRow(centered: true),
              const SizedBox(height: 12),
            ],
          ),
        );
    }
  }

  Widget _buildExportCanvas() {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (!_isTransparentMode) ...[
          if (_photoFile != null)
            Image.file(_photoFile!, fit: BoxFit.cover)
          else
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1D2421), Color(0xFF0D0F0E)],
                ),
              ),
            ),
          // Bottom scrim keeps white stats readable over bright photos.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.45, 1.0],
                colors: [
                  Colors.black.withValues(alpha: 0.25),
                  Colors.black.withValues(alpha: 0.15),
                  Colors.black.withValues(alpha: 0.78),
                ],
              ),
            ),
          ),
        ],
        _buildOverlayContent(),
      ],
    );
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
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Share Activity',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Photo Overlay & Transparent PNG Sticker',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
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
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 340),
                        child: AspectRatio(
                          aspectRatio: 4 / 5,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                // Checkerboard stays outside RepaintBoundary so PNG keeps alpha.
                                if (_isTransparentMode)
                                  const CustomPaint(
                                    painter: CheckerboardPainter(),
                                  ),
                                RepaintBoundary(
                                  key: _boundaryKey,
                                  child: _buildExportCanvas(),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Background Mode',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _OptionChip(
                            label: 'Photo Overlay',
                            icon: Icons.photo_outlined,
                            selected: !_isTransparentMode,
                            onTap: () =>
                                setState(() => _isTransparentMode = false),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _OptionChip(
                            label: 'Transparent PNG',
                            icon: Icons.grid_on_rounded,
                            selected: _isTransparentMode,
                            onTap: () =>
                                setState(() => _isTransparentMode = true),
                          ),
                        ),
                      ],
                    ),
                    if (!_isTransparentMode) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _pickPhoto,
                          icon: const Icon(Icons.add_photo_alternate_outlined),
                          label: Text(
                            _photoFile == null
                                ? 'Pilih Foto dari Galeri'
                                : 'Ganti Foto',
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: AppColors.borderCard),
                            backgroundColor: AppColors.bgCard,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    const Text(
                      'Layout Preset',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _PresetChip(
                          label: 'Minimal Bottom',
                          selected: _preset == ShareLayoutPreset.minimalBottom,
                          onTap: () => setState(
                            () => _preset = ShareLayoutPreset.minimalBottom,
                          ),
                        ),
                        _PresetChip(
                          label: 'Centered Route',
                          selected: _preset == ShareLayoutPreset.centeredRoute,
                          onTap: () => setState(
                            () => _preset = ShareLayoutPreset.centeredRoute,
                          ),
                        ),
                        _PresetChip(
                          label: 'Stats Only',
                          selected: _preset == ShareLayoutPreset.statsOnly,
                          onTap: () => setState(
                            () => _preset = ShareLayoutPreset.statsOnly,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Text(
                          'Route Color',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(width: 14),
                        _ColorDot(
                          label: 'Lime',
                          color: _electricLime,
                          selected: _routeColor == _electricLime,
                          onTap: () =>
                              setState(() => _routeColor = _electricLime),
                        ),
                        const SizedBox(width: 10),
                        _ColorDot(
                          label: 'White',
                          color: _pureWhite,
                          selected: _routeColor == _pureWhite,
                          onTap: () => setState(() => _routeColor = _pureWhite),
                        ),
                      ],
                    ),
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
                      height: 52,
                      child: OutlinedButton.icon(
                        onPressed: _isExporting ? null : _savePngToGallery,
                        icon: const Icon(Icons.download_rounded, size: 20),
                        label: const Text('Save PNG'),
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
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: _isExporting ? null : _sharePng,
                        icon: _isExporting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.bgDark,
                                ),
                              )
                            : const Icon(Icons.share_rounded, size: 20),
                        label: const Text('Share'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _electricLime,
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

class _OptionChip extends StatelessWidget {
  const _OptionChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: selected ? AppColors.runIconBg : AppColors.bgCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.accentLime : AppColors.borderCard,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? AppColors.accentLime : AppColors.muted,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected ? AppColors.accentLime : Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.runIconBg : AppColors.bgCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.accentLime : AppColors.borderCard,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? AppColors.accentLime : AppColors.muted,
          ),
        ),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.accentLime : AppColors.borderCard,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
