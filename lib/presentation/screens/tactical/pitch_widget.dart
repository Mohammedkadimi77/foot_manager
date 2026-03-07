import 'package:flutter/material.dart';

class PitchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    final rect = Rect.fromLTWH(0, 0, size.width, size.height);

    // 1. Contour du terrain
    canvas.drawRect(rect, paint);

    // 2. Ligne médiane et rond central
    canvas.drawLine(Offset(0, size.height / 2), Offset(size.width, size.height / 2), paint);
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), 50, paint);
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), 2, paint..style = PaintingStyle.fill);

    // 3. Surfaces de réparation (Haut et Bas)
    _drawPenaltyArea(canvas, size, paint, isTop: true);
    _drawPenaltyArea(canvas, size, paint, isTop: false);
    
    // 4. Les Corners
    double cornerSize = 15;
    canvas.drawArc(Rect.fromLTWH(-cornerSize, -cornerSize, cornerSize*2, cornerSize*2), 0, 1.5, false, paint..style = PaintingStyle.stroke);
  }

  void _drawPenaltyArea(Canvas canvas, Size size, Paint paint, {required bool isTop}) {
    double areaW = size.width * 0.6;
    double areaH = size.height * 0.15;
    double xPos = (size.width - areaW) / 2;
    double yPos = isTop ? 0 : size.height - areaH;

    // Grande surface
    canvas.drawRect(Rect.fromLTWH(xPos, yPos, areaW, areaH), paint);
    
    // Point de pénalty
    double penaltyY = isTop ? size.height * 0.11 : size.height * 0.89;
    canvas.drawCircle(Offset(size.width / 2, penaltyY), 2, paint..style = PaintingStyle.fill);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}