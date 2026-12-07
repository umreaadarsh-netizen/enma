import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/route_point.dart';
import '../theme/enma_colors.dart';

/// Lightweight vector preview of a GPS route, usable both in History cards
/// and as the draggable sticker overlay on photo cards.
class RouteMiniPreview extends StatelessWidget {
  const RouteMiniPreview({
    super.key,
    required this.points,
    this.strokeWidth = 3.5,
    this.lineColor = EnmaColors.accent,
    this.startDotColor = Colors.white,
    this.endDotColor = EnmaColors.accent,
    this.showBackgroundGrid = true,
    this.padding = 10.0,
  });

  final List<RoutePoint> points;
  final double strokeWidth;
  final Color lineColor;
  final Color startDotColor;
  final Color endDotColor;
  final bool showBackgroundGrid;
  final double padding;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _RouteMiniPainter(
        points: points,
        strokeWidth: strokeWidth,
        lineColor: lineColor,
        startDotColor: startDotColor,
        endDotColor: endDotColor,
        showBackgroundGrid: showBackgroundGrid,
        padding: padding,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _RouteMiniPainter extends CustomPainter {
  const _RouteMiniPainter({
    required this.points,
    required this.strokeWidth,
    required this.lineColor,
    required this.startDotColor,
    required this.endDotColor,
    required this.showBackgroundGrid,
    required this.padding,
  });

  final List<RoutePoint> points;
  final double strokeWidth;
  final Color lineColor;
  final Color startDotColor;
  final Color endDotColor;
  final bool showBackgroundGrid;
  final double padding;

  @override
  void paint(Canvas canvas, Size size) {
    if (showBackgroundGrid) {
      final bgPaint = Paint()..color = EnmaColors.surfaceSubtle;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(10),
        ),
        bgPaint,
      );

      final gridPaint = Paint()
        ..color = EnmaColors.border.withValues(alpha: 0.7)
        ..strokeWidth = 0.8;
      for (double x = 16; x < size.width; x += 20) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
      }
      for (double y = 16; y < size.height; y += 20) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
      }
    }

    if (points.isEmpty) return;

    final usableW = math.max(1.0, size.width - padding * 2);
    final usableH = math.max(1.0, size.height - padding * 2);

    var minLat = double.infinity;
    var maxLat = -double.infinity;
    var minLng = double.infinity;
    var maxLng = -double.infinity;

    for (final pt in points) {
      if (pt.latitude < minLat) minLat = pt.latitude;
      if (pt.latitude > maxLat) maxLat = pt.latitude;
      if (pt.longitude < minLng) minLng = pt.longitude;
      if (pt.longitude > maxLng) maxLng = pt.longitude;
    }

    final midLatRad = ((minLat + maxLat) * 0.5) * math.pi / 180.0;
    final cosLat = math.cos(midLatRad).abs().clamp(0.2, 1.0);
    final spanX = math.max((maxLng - minLng) * cosLat, 1e-5);
    final spanY = math.max(maxLat - minLat, 1e-5);

    final scale = math.min(usableW / spanX, usableH / spanY);
    final drawnW = spanX * scale;
    final drawnH = spanY * scale;
    final offsetX = (size.width - drawnW) * 0.5;
    final offsetY = (size.height - drawnH) * 0.5;

    Offset project(RoutePoint pt) {
      final nx = (pt.longitude - minLng) * cosLat * scale;
      final ny = (maxLat - pt.latitude) * scale;
      return Offset(offsetX + nx, offsetY + ny);
    }

    final projected = points.map(project).toList(growable: false);

    if (projected.length >= 2) {
      final path = Path()..moveTo(projected.first.dx, projected.first.dy);
      for (var i = 1; i < projected.length; i++) {
        path.lineTo(projected[i].dx, projected[i].dy);
      }

      if (!showBackgroundGrid) {
        final shadowPaint = Paint()
          ..color = Colors.black.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth + 2.5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
        canvas.drawPath(path, shadowPaint);
      }

      final linePaint = Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(path, linePaint);
    }

    final dotRadius = math.max(3.2, strokeWidth * 0.85);
    final startPos = projected.first;
    canvas.drawCircle(
      startPos,
      dotRadius + 1.5,
      Paint()..color = Colors.black.withValues(alpha: 0.35),
    );
    canvas.drawCircle(startPos, dotRadius, Paint()..color = startDotColor);

    if (projected.length >= 2) {
      final endPos = projected.last;
      canvas.drawCircle(
        endPos,
        dotRadius + 1.5,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(endPos, dotRadius, Paint()..color = endDotColor);
    }
  }

  @override
  bool shouldRepaint(covariant _RouteMiniPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.showBackgroundGrid != showBackgroundGrid;
}
