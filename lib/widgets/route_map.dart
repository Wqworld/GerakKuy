import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:gerakkuy/theme/app_colors.dart';

/// OpenStreetMap card used on setup, live tracking and summary screens.
class RouteMap extends StatefulWidget {
  const RouteMap({
    super.key,
    required this.accentColor,
    this.path = const [],
    this.guidePath = const [],
    this.current,
    this.badgeText,
    this.fitPath = false,
    this.height,
    this.onMapTap,
  });

  final Color accentColor;
  final List<LatLng> path;

  /// Optional dashed reference route shown underneath [path] while tracking.
  final List<LatLng> guidePath;
  final LatLng? current;
  final String? badgeText;

  /// true: frame the whole route once (summary/preview). false: follow [current].
  final bool fitPath;
  final double? height;
  final void Function(LatLng)? onMapTap;

  @override
  State<RouteMap> createState() => _RouteMapState();
}

class _RouteMapState extends State<RouteMap> {
  // Monas, Jakarta: shown until the first GPS fix arrives.
  static const _fallbackCenter = LatLng(-6.1754, 106.8272);

  final _controller = MapController();
  bool _ready = false;

  @override
  void didUpdateWidget(RouteMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_ready) return;

    if (widget.fitPath && widget.path.length >= 2) {
      final pathChanged = widget.path.length != oldWidget.path.length ||
          (oldWidget.path.isNotEmpty &&
              (widget.path.first != oldWidget.path.first ||
                  widget.path.last != oldWidget.path.last));
      if (pathChanged || !oldWidget.fitPath) {
        _controller.fitCamera(
          CameraFit.coordinates(
            coordinates: widget.path,
            padding: const EdgeInsets.all(40),
            maxZoom: 17,
          ),
        );
        return;
      }
    }

    final current = widget.current;
    if (!widget.fitPath && current != null && current != oldWidget.current) {
      _controller.move(current, _controller.camera.zoom);
    }
  }

  @override
  Widget build(BuildContext context) {
    final path = widget.path;
    final current = widget.current;
    final canFit = widget.fitPath && path.length >= 2;

    return Container(
      height: widget.height,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderCard),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: Stack(
          children: [
            FlutterMap(
              mapController: _controller,
              options: MapOptions(
                initialCenter:
                    current ?? (path.isNotEmpty ? path.last : _fallbackCenter),
                initialZoom: 16,
                initialCameraFit: canFit
                    ? CameraFit.coordinates(
                        coordinates: path,
                        padding: const EdgeInsets.all(40),
                        maxZoom: 17,
                      )
                    : null,
                backgroundColor: const Color(0xFF131715),
                onMapReady: () => _ready = true,
                onTap: widget.onMapTap != null
                    ? (_, point) => widget.onMapTap!(point)
                    : null,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.gerakkuy',
                  tileBuilder: darkModeTileBuilder,
                ),
                if (widget.guidePath.length >= 2)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: widget.guidePath,
                        color: widget.accentColor.withValues(alpha: 0.45),
                        strokeWidth: 4,
                        pattern: StrokePattern.dashed(
                          segments: const [10, 8],
                        ),
                      ),
                    ],
                  ),
                if (path.length >= 2)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: path,
                        color: widget.accentColor,
                        strokeWidth: 5,
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    if (path.isNotEmpty)
                      Marker(
                        point: path.first,
                        width: 14,
                        height: 14,
                        child: const _Dot(color: AppColors.accentMint, size: 12),
                      ),
                    if (current != null)
                      Marker(
                        point: current,
                        width: 28,
                        height: 28,
                        child: _Dot(color: widget.accentColor, size: 12, halo: true),
                      ),
                  ],
                ),
              ],
            ),
            if (widget.badgeText != null)
              Positioned(
                top: 14,
                left: 14,
                right: 14,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.bgDark.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: widget.accentColor.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      widget.badgeText!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: widget.accentColor,
                      ),
                    ),
                  ),
                ),
              ),
            // Attribution is required by the OpenStreetMap tile usage policy.
            Positioned(
              right: 8,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.bgDark.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  '© OpenStreetMap contributors',
                  style: TextStyle(fontSize: 10, color: AppColors.muted),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color, required this.size, this.halo = false});

  final Color color;
  final double size;
  final bool halo;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      decoration: halo
          ? BoxDecoration(
              color: color.withValues(alpha: 0.25),
              shape: BoxShape.circle,
            )
          : null,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.bgDark, width: 2),
        ),
      ),
    );
  }
}
