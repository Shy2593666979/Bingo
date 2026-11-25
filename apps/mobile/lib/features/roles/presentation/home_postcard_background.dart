import 'package:bingo/core/theme/home_palette.dart';
import 'package:flutter/material.dart';

/// Organic double-cloud wave silhouette matching Concept 1's warm editorial hero.
class HomePostcardBackground extends CustomPainter {
  const HomePostcardBackground({
    this.topColor = HomePalette.heroTop,
    this.bottomColor = HomePalette.heroBottom,
    this.hillColor = const Color(0xFFF3B89B),
  });

  final Color topColor;
  final Color bottomColor;
  final Color hillColor;

  static Path organicPath(Size size) {
    final w = size.width;
    final h = size.height;
    const r = 28.0;
    return Path()
      // Left edge rising into a lush rounded cloud crest behind the title
      ..moveTo(0, h * .28)
      ..cubicTo(0, h * .07, w * .13, 0, w * .27, h * .03)
      // Pronounced organic valley dip behind the character's left silhouette
      ..cubicTo(w * .38, h * .05, w * .42, h * .15, w * .52, h * .14)
      // Second soft cloud lobe swelling behind the character's right side
      ..cubicTo(w * .66, h * .12, w * .76, h * .04, w * .89, h * .08)
      ..cubicTo(w * .97, h * .11, w, h * .19, w, h * .30)
      // Right edge & bottom rounded corners
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = organicPath(size);
    final bounds = Offset.zero & size;

    // Warm diffuse elevation shadow matching Concept 1
    canvas.drawPath(
      path.shift(const Offset(0, 10)),
      Paint()
        ..color = const Color(0x1EA6603F)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );

    // Horizontal left-to-right editorial gradient (creamy left -> lush peach right)
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            topColor,
            Color.lerp(topColor, bottomColor, 0.45)!,
            bottomColor,
          ],
          stops: const [0.0, 0.48, 1.0],
        ).createShader(bounds),
    );

    // Clip soft layered depth inside the organic silhouette
    canvas.save();
    canvas.clipPath(path);

    // Soft warm apricot ground contour sweeping up behind character
    final innerWave = Path()
      ..moveTo(0, size.height * .76)
      ..cubicTo(
        size.width * .32,
        size.height * .64,
        size.width * .56,
        size.height * .48,
        size.width,
        size.height * .32,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      innerWave,
      Paint()..color = hillColor.withValues(alpha: .36),
    );

    // Luminous studio halo right behind the character portrait
    final halo = Offset(size.width * .68, size.height * .42);
    canvas.drawCircle(
      halo,
      size.height * .68,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: .54),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: halo, radius: size.height * .68)),
    );
    canvas.restore();

    // Subtle warm-white edge sheen
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = Colors.white.withValues(alpha: .55),
    );
  }

  @override
  bool shouldRepaint(covariant HomePostcardBackground oldDelegate) =>
      oldDelegate.topColor != topColor ||
      oldDelegate.bottomColor != bottomColor ||
      oldDelegate.hillColor != hillColor;
}
