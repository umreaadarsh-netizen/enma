import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/route_point.dart';
import '../theme/enma_colors.dart';
import '../theme/enma_typography.dart';

/// Full interactive OpenStreetMap view showing a saved run's route, start dot, and finish dot.
class RouteMapView extends StatelessWidget {
  const RouteMapView({
    super.key,
    required this.points,
    this.height = 240,
    this.interactive = true,
  });

  final List<RoutePoint> points;
  final double height;
  final bool interactive;

  @override
  Widget build(BuildContext context) {
    final latLngs = points.map((p) => p.toLatLng()).toList(growable: false);
    final hasRoute = latLngs.length >= 2;
    final fallbackCenter = latLngs.isNotEmpty
        ? latLngs.first
        : const LatLng(37.7749, -122.4194);

    final CameraFit? initialCameraFit = hasRoute
        ? CameraFit.bounds(
            bounds: LatLngBounds.fromPoints(latLngs),
            padding: const EdgeInsets.all(32),
            maxZoom: 17,
          )
        : null;

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: EnmaColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(EnmaColors.cardRadius),
        border: Border.all(color: EnmaColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: latLngs.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.map_outlined,
                    size: 32,
                    color: EnmaColors.textMuted,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'No GPS route points recorded',
                    style: EnmaTypography.bodySecondary(fontSize: 12),
                  ),
                ],
              ),
            )
          : FlutterMap(
              options: MapOptions(
                initialCenter: fallbackCenter,
                initialZoom: 15.5,
                initialCameraFit: initialCameraFit,
                interactionOptions: InteractionOptions(
                  flags: interactive
                      ? InteractiveFlag.all
                      : InteractiveFlag.none,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.enma.enma',
                ),
                if (hasRoute)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: latLngs,
                        strokeWidth: 5.0,
                        color: EnmaColors.accent,
                        strokeCap: StrokeCap.round,
                        strokeJoin: StrokeJoin.round,
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    // Start marker: white dot with subtle dark border
                    Marker(
                      point: latLngs.first,
                      width: 16,
                      height: 16,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: EnmaColors.textPrimary,
                            width: 2.5,
                          ),
                        ),
                      ),
                    ),
                    // Finish marker: orange dot with white border
                    if (latLngs.length >= 2)
                      Marker(
                        point: latLngs.last,
                        width: 18,
                        height: 18,
                        child: Container(
                          decoration: BoxDecoration(
                            color: EnmaColors.accent,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white,
                              width: 2.5,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
    );
  }
}
