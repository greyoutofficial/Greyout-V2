import 'package:flutter/material.dart';

/// A Neo-Brutalist Leaf Icon with bold black outline, chunky organic-geometric
/// curves, and a clean stencil spine + branching veins.
class NeoBrutalistLeafIcon extends StatelessWidget {
  final double size;
  final Color color;
  final Color outlineColor;
  final double strokeWidth;

  const NeoBrutalistLeafIcon({
    super.key,
    this.size = 22,
    required this.color,
    this.outlineColor = const Color(0xFF000000),
    this.strokeWidth = 1.2,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _NeoBrutalistLeafPainter(
          fillColor: color,
          outlineColor: outlineColor,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

class _NeoBrutalistLeafPainter extends CustomPainter {
  final Color fillColor;
  final Color outlineColor;
  final double strokeWidth;

  const _NeoBrutalistLeafPainter({
    required this.fillColor,
    required this.outlineColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24.0;

    final leafFillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;

    final outlinePaint = Paint()
      ..color = outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * scale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final stemOutlinePaint = Paint()
      ..color = outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (strokeWidth * 1.8) * scale
      ..strokeCap = StrokeCap.round;

    final stemFillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (strokeWidth * 1.1) * scale
      ..strokeCap = StrokeCap.round;

    // Stem: (3.0, 21.0) -> (4.5, 19.0) -> (6.0, 17.5)
    final stemPath = Path()
      ..moveTo(3.0 * scale, 21.0 * scale)
      ..quadraticBezierTo(4.5 * scale, 19.0 * scale, 6.0 * scale, 17.5 * scale);

    // Draw stem black outline then colored center
    canvas.drawPath(stemPath, stemOutlinePaint);
    canvas.drawPath(stemPath, stemFillPaint);

    // Leaf body
    final leafPath = Path()
      ..moveTo(5.5 * scale, 17.5 * scale)
      ..cubicTo(
        3.5 * scale, 11.0 * scale,
        9.0 * scale, 4.0 * scale,
        19.5 * scale, 4.0 * scale,
      )
      ..cubicTo(
        20.5 * scale, 11.5 * scale,
        15.0 * scale, 18.5 * scale,
        5.5 * scale, 17.5 * scale,
      )
      ..close();

    // 1. Draw solid color fill
    canvas.drawPath(leafPath, leafFillPaint);

    // 2. Draw outer brutalist black border
    canvas.drawPath(leafPath, outlinePaint);

    // 3. Central spine and branching veins
    final veinPath = Path()
      // Center spine
      ..moveTo(6.0 * scale, 17.0 * scale)
      ..quadraticBezierTo(11.5 * scale, 11.5 * scale, 16.5 * scale, 6.5 * scale)
      // Left branch
      ..moveTo(10.5 * scale, 12.5 * scale)
      ..lineTo(7.5 * scale, 10.5 * scale)
      // Right branch
      ..moveTo(13.0 * scale, 10.0 * scale)
      ..lineTo(16.5 * scale, 11.5 * scale);

    canvas.drawPath(veinPath, outlinePaint);
  }

  @override
  bool shouldRepaint(covariant _NeoBrutalistLeafPainter oldDelegate) {
    return oldDelegate.fillColor != fillColor ||
        oldDelegate.outlineColor != outlineColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
