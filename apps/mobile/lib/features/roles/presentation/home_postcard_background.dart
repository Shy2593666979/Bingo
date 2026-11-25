import 'package:bingo/core/theme/home_palette.dart';
import 'package:flutter/material.dart';

/// Soft warm editorial background with an organic curved studio hill behind the companion.
class HomePostcardBackground extends CustomPainter {
  const HomePostcardBackground({
    this.topColor = HomePalette.heroTop,
    this.bottomColor = HomePalette.heroBottom,
    this.hillColor = const Color(0xFFF9CDB5),
  });

  final Color topColor;
  final Color bottomColor;
  final Color hillColor;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [topColor, bottomColor],
        ).createShader(bounds),
    );

    // Soft organic curved studio backdrop behind the character on the right
    final hill = Path()
      ..moveTo(0, size.height * .36)
      ..cubicTo(
        size.width * .18,
        size.height * .12,
        size.width * .42,
        size.height * .08,
        size.width * .58,
        size.height * .20,
      )
      ..cubicTo(
        size.width * .74,
        size.height * .32,
        size.width * .88,
        size.height * .16,
        size.width,
        size.height * .28,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      hill,
      Paint()..color = hillColor.withValues(alpha: .36),
    );

    // Subtle luminous studio glow behind portrait
    final glowCenter = Offset(size.width * .74, size.height * .48);
    canvas.drawCircle(
      glowCenter,
      size.height * .55,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: .58),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(
          Rect.fromCircle(center: glowCenter, radius: size.height * .55),
        ),
    );
  }

  @override
  bool shouldRepaint(covariant HomePostcardBackground oldDelegate) =>
      oldDelegate.topColor != topColor ||
      oldDelegate.bottomColor != bottomColor ||
      oldDelegate.hillColor != hillColor;
}
