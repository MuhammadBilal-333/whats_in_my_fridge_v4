import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Custom vector Chef Hat + Leaves brand emblem matching the Figma showcase.
class BrandLogo extends StatelessWidget {
  final double size;
  const BrandLogo({super.key, this.size = 76});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BrandLogoPainter(),
      ),
    );
  }
}

class _BrandLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final strokePaint = Paint()
      ..color = AppColors.darkGreen
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.036).clamp(1.8, 3.4)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillWhite = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final leafPaint = Paint()
      ..color = AppColors.primaryGreen
      ..style = PaintingStyle.fill;

    final leafVeinPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.016).clamp(1.0, 1.8)
      ..strokeCap = StrokeCap.round;

    // Left leaf
    final leftLeaf = Path()
      ..moveTo(w * 0.24, h * 0.72)
      ..quadraticBezierTo(w * 0.03, h * 0.64, w * 0.06, h * 0.42)
      ..quadraticBezierTo(w * 0.22, h * 0.46, w * 0.24, h * 0.72)
      ..close();
    canvas.drawPath(leftLeaf, leafPaint);
    canvas.drawLine(
      Offset(w * 0.22, h * 0.69),
      Offset(w * 0.11, h * 0.50),
      leafVeinPaint,
    );

    // Right leaf
    final rightLeaf = Path()
      ..moveTo(w * 0.76, h * 0.72)
      ..quadraticBezierTo(w * 0.97, h * 0.64, w * 0.94, h * 0.42)
      ..quadraticBezierTo(w * 0.78, h * 0.46, w * 0.76, h * 0.72)
      ..close();
    canvas.drawPath(rightLeaf, leafPaint);
    canvas.drawLine(
      Offset(w * 0.78, h * 0.69),
      Offset(w * 0.89, h * 0.50),
      leafVeinPaint,
    );

    // Chef Hat puffy crown
    final hatPath = Path()
      ..moveTo(w * 0.28, h * 0.56)
      ..cubicTo(w * 0.17, h * 0.50, w * 0.18, h * 0.30, w * 0.32, h * 0.28)
      ..cubicTo(w * 0.36, h * 0.14, w * 0.64, h * 0.14, w * 0.68, h * 0.28)
      ..cubicTo(w * 0.82, h * 0.30, w * 0.83, h * 0.50, w * 0.72, h * 0.56)
      ..lineTo(w * 0.72, h * 0.82)
      ..quadraticBezierTo(w * 0.72, h * 0.87, w * 0.66, h * 0.87)
      ..lineTo(w * 0.34, h * 0.87)
      ..quadraticBezierTo(w * 0.28, h * 0.87, w * 0.28, h * 0.82)
      ..close();

    canvas.drawPath(hatPath, fillWhite);
    canvas.drawPath(hatPath, strokePaint);

    // Chef hat headband line + fridge handle accent
    canvas.drawLine(
      Offset(w * 0.29, h * 0.62),
      Offset(w * 0.71, h * 0.62),
      strokePaint,
    );

    final accentPaint = Paint()
      ..color = AppColors.primaryGreen
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.36, h * 0.71, w * 0.28, h * 0.045),
        Radius.circular(w * 0.03),
      ),
      accentPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
