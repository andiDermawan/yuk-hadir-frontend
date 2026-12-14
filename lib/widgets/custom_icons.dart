import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class FaceScanLogo extends StatelessWidget {
  final double size;
  final Color color;

  const FaceScanLogo({
    super.key,
    this.size = 54,
    this.color = AppColors.textPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _FaceScanPainter(color: color),
      ),
    );
  }
}

class _FaceScanPainter extends CustomPainter {
  final Color color;
  _FaceScanPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.085
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;
    final corner = w * 0.22;
    final pad = w * 0.1;

    canvas.drawPath(
      Path()
        ..moveTo(pad, pad + corner)
        ..lineTo(pad, pad)
        ..lineTo(pad + corner, pad),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w - pad - corner, pad)
        ..lineTo(w - pad, pad)
        ..lineTo(w - pad, pad + corner),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(pad, h - pad - corner)
        ..lineTo(pad, h - pad)
        ..lineTo(pad + corner, h - pad),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w - pad - corner, h - pad)
        ..lineTo(w - pad, h - pad)
        ..lineTo(w - pad, h - pad - corner),
      paint,
    );

    final eyePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.085
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
        Offset(w * 0.38, h * 0.38), Offset(w * 0.38, h * 0.45), eyePaint);
    canvas.drawLine(
        Offset(w * 0.62, h * 0.38), Offset(w * 0.62, h * 0.45), eyePaint);

    final smileRect = Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.54), width: w * 0.32, height: h * 0.24);
    canvas.drawArc(smileRect, 0.2, 2.74, false, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
