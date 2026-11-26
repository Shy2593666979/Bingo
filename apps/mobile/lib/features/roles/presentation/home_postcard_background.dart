import 'package:bingo/core/theme/home_palette.dart';
import 'package:flutter/material.dart';

/// Soft borderless asymmetric peach cloud silhouette 1:1 matching Concept 1.
class HomePostcardBackground extends CustomPainter {
  const HomePostcardBackground({
    this.topColor = HomePalette.heroTop,
    this.bottomColor = HomePalette.heroBottom,
    this.hillColor = HomePalette.heroMiddle,
  });

  final Color topColor;
  final Color bottomColor;
  final Color hillColor;

  static const double bottomCornerRadius = 36.0;

  static Path organicPath(Size size) {
    final w = size.width;
    final h = size.height;
    const r = bottomCornerRadius;
    return Path()
      // Soft pillowy left curve sweeping up into the tall left cloud dome
      ..moveTo(0, h * .40)
      ..cubicTo(0, h * .11, w * .10, h * .01, w * .23, h * .02)
      // Gentle scalloped dip behind the character's left silhouette
      ..cubicTo(w * .31, h * .03, w * .34, h * .10, w * .41, h * .09)
      // Center swell hidden smoothly behind the character's head
      ..cubicTo(w * .54, h * .07, w * .68, h * .09, w * .78, h * .18)
      // Distinct lower, softer right cloud ear framing the right shoulder
      ..cubicTo(w * .85, h * .14, w * .93, h * .14, w * .97, h * .24)
      ..cubicTo(w, h * .31, w, h * .38, w, h * .46)
      // Smooth side down into generous pillowy bottom-right corner
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      // Bottom edge into generous pillowy bottom-left corner
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = organicPath(size);
    final bounds = Offset.zero & size;

    // Whisper-soft warm ambient diffusion beneath the cloud (no harsh edges)
    canvas.drawPath(
      path.shift(const Offset(0, 8)),
      Paint()
        ..color = const Color(0x16B36946)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );

    // Silky, airbrushed continuous blush-to-peach cloud gradient (no hard stripes!)
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: const Alignment(-1.0, -0.35),
          end: const Alignment(1.0, 0.45),
          colors: [
            topColor,
            hillColor,
            bottomColor,
          ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(bounds),
    );

    // Soft atmospheric lighting depth clipped cleanly inside the cloud
    canvas.save();
    canvas.clipPath(path);

    // Subtle warm sunlit haze behind the left text for creamy softness
    final leftBloom = Offset(size.width * .18, size.height * .45);
    canvas.drawCircle(
      leftBloom,
      size.height * .72,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: .28),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(
            Rect.fromCircle(center: leftBloom, radius: size.height * .72)),
    );

    // Warm studio backlight directly behind the character's head & shoulders
    final halo = Offset(size.width * .68, size.height * .46);
    canvas.drawCircle(
      halo,
      size.height * .78,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFF4EA).withValues(alpha: .46),
            bottomColor.withValues(alpha: .16),
            Colors.transparent,
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(Rect.fromCircle(center: halo, radius: size.height * .78)),
    );

    // Gentle creamy floor mist softening the very bottom edge
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * .72, size.width, size.height * .28),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0),
            const Color(0xFFFFF5EC).withValues(alpha: .32),
          ],
        ).createShader(
            Rect.fromLTWH(0, size.height * .72, size.width, size.height * .28)),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant HomePostcardBackground oldDelegate) =>
      oldDelegate.topColor != topColor ||
      oldDelegate.bottomColor != bottomColor ||
      oldDelegate.hillColor != hillColor;
}

/// Clips only the bottom-right pillowy corner of the Hero portrait while letting
/// the top of the character pop out freely above the cloud.
class HeroPortraitBottomClipper extends CustomClipper<Path> {
  const HeroPortraitBottomClipper();

  @override
  Path getClip(Size size) {
    const r = HomePostcardBackground.bottomCornerRadius;
    return Path()
      ..moveTo(0, -160)
      ..lineTo(size.width, -160)
      ..lineTo(size.width, size.height - r)
      ..quadraticBezierTo(size.width, size.height, size.width - r, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(covariant HeroPortraitBottomClipper oldClipper) => false;
}

/// Clips strictly to the exact organic cloud silhouette of [HomePostcardBackground],
/// so opaque user-uploaded photos melt panoramically into the right side of the
/// cloud card without hard top edges or protruding corners.
class HomePostcardCloudClipper extends CustomClipper<Path> {
  const HomePostcardCloudClipper();

  @override
  Path getClip(Size size) => HomePostcardBackground.organicPath(size);

  @override
  bool shouldReclip(covariant HomePostcardCloudClipper oldClipper) => false;
}
