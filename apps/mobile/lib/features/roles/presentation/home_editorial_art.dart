import 'dart:math' as math;
import 'package:bingo/core/theme/home_palette.dart';
import 'package:flutter/material.dart';

/// Hand-crafted coral "Bingo" wordmark with playful 3-ray sparks.
class BingoEditorialMark extends StatelessWidget {
  const BingoEditorialMark({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bingo',
          style: TextStyle(
            fontSize: 27,
            height: 1.05,
            fontWeight: FontWeight.w900,
            fontStyle: FontStyle.italic,
            letterSpacing: -0.9,
            color: HomePalette.accent,
            shadows: [
              Shadow(
                color: HomePalette.accent.withValues(alpha: .16),
                offset: const Offset(0, 2),
                blurRadius: 6,
              ),
            ],
          ),
        ),
        const SizedBox(width: 2),
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: SizedBox(
            width: 14,
            height: 14,
            child: CustomPaint(painter: _SparksPainter(color: HomePalette.accent)),
          ),
        ),
      ],
    );
  }
}

/// Decorative warm coral sparks floating near the companion hero portrait.
class WarmSparksDecoration extends StatelessWidget {
  const WarmSparksDecoration({this.color = const Color(0xFFE47B5B), super.key});
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 22,
        height: 22,
        child: CustomPaint(painter: _SparksPainter(color: color, strokeWidth: 2.6)),
      );
}

class _SparksPainter extends CustomPainter {
  const _SparksPainter({required this.color, this.strokeWidth = 2.0});
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    final w = size.width;
    final h = size.height;
    canvas.drawLine(Offset(w * .14, h * .40), Offset(w * .28, h * .08), paint);
    canvas.drawLine(Offset(w * .40, h * .58), Offset(w * .82, h * .28), paint);
    canvas.drawLine(Offset(w * .48, h * .86), Offset(w * .92, h * .82), paint);
  }

  @override
  bool shouldRepaint(covariant _SparksPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}

/// Pure vector 3D clay-shaded game controller matching the warm editorial design.
class ClayGamepadIllustration extends StatelessWidget {
  const ClayGamepadIllustration({this.size = 54, super.key});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size * .88,
        child: const CustomPaint(painter: _ClayGamepadPainter()),
      );
}

class _ClayGamepadPainter extends CustomPainter {
  const _ClayGamepadPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 100;
    final sy = size.height / 88;
    canvas.save();
    canvas.scale(sx, sy);

    // Playful coral sparks above controller
    final spark = Paint()
      ..color = const Color(0xFFE37858)
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(48, 12), const Offset(53, 3), spark);
    canvas.drawLine(const Offset(60, 18), const Offset(70, 11), spark);

    // Soft warm ground contact shadow
    canvas.drawOval(
      const Rect.fromLTWH(16, 68, 68, 14),
      Paint()
        ..color = const Color(0x38BA6A4D)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    // Tilt controller slightly for playful 3D charm
    canvas.save();
    canvas.translate(50, 48);
    canvas.rotate(-0.18);
    canvas.translate(-50, -48);

    // Ergonomic plump gamepad silhouette
    final body = Path()
      ..moveTo(28, 25)
      ..cubicTo(42, 22, 58, 22, 72, 25)
      ..cubicTo(86, 28, 93, 42, 91, 57)
      ..cubicTo(89, 69, 80, 74, 72, 71)
      ..cubicTo(65, 68, 62, 60, 56, 59)
      ..cubicTo(52, 58, 48, 58, 44, 59)
      ..cubicTo(38, 60, 35, 68, 28, 71)
      ..cubicTo(20, 74, 11, 69, 9, 57)
      ..cubicTo(7, 42, 14, 28, 28, 25)
      ..close();

    // Soft drop shadow behind body
    canvas.drawPath(
      body.shift(const Offset(0, 4)),
      Paint()
        ..color = const Color(0x33B06B50)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // 3D clay body bottom thickness / bevel
    canvas.drawPath(
      body.shift(const Offset(0, 2.5)),
      Paint()..color = const Color(0xFFE1C9B8),
    );

    // Main creamy 3D gradient fill
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFFCF9),
            Color(0xFFFDF2E8),
            Color(0xFFEED8C7),
          ],
          stops: [0.0, 0.55, 1.0],
        ).createShader(const Rect.fromLTWH(8, 22, 84, 52)),
    );

    // Soft inner specular rim along upper edge
    canvas.drawPath(
      Path()
        ..moveTo(24, 30)
        ..cubicTo(40, 25, 60, 25, 76, 30),
      Paint()
        ..color = const Color(0xCCFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
    );

    // Left 3D terracotta coral D-pad (+)
    final dpadH = RRect.fromRectAndRadius(
      const Rect.fromLTWH(20, 41.5, 21, 7.5),
      const Radius.circular(3.5),
    );
    final dpadV = RRect.fromRectAndRadius(
      const Rect.fromLTWH(26.75, 34.75, 7.5, 21),
      const Radius.circular(3.5),
    );
    final dpadShadow = Paint()
      ..color = const Color(0x40A84427)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.8);
    canvas.drawRRect(dpadH.shift(const Offset(0, 2)), dpadShadow);
    canvas.drawRRect(dpadV.shift(const Offset(0, 2)), dpadShadow);

    final dpadFill = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFF08766), Color(0xFFDC6242)],
      ).createShader(const Rect.fromLTWH(20, 34, 22, 22));
    canvas.drawRRect(dpadH, dpadFill);
    canvas.drawRRect(dpadV, dpadFill);

    // Tiny gloss on D-pad
    canvas.drawCircle(
      const Offset(29.5, 38.5),
      1.6,
      Paint()..color = const Color(0x88FFFFFF),
    );

    // Right 4 coral action buttons in diamond formation
    const buttons = <Offset>[
      Offset(69, 36.5), // top
      Offset(77, 44.5), // right
      Offset(69, 52.5), // bottom
      Offset(61, 44.5), // left
    ];
    for (final center in buttons) {
      // Button shadow
      canvas.drawCircle(
        center.translate(0, 1.8),
        4.2,
        Paint()..color = const Color(0x389D3D22),
      );
      // Button 3D dome
      canvas.drawCircle(
        center,
        4.1,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.35),
            radius: 0.9,
            colors: const [Color(0xFFF59373), Color(0xFFDC6141)],
          ).createShader(Rect.fromCircle(center: center, radius: 4.1)),
      );
      // Tiny highlight dot
      canvas.drawCircle(
        center.translate(-1.2, -1.2),
        1.1,
        Paint()..color = const Color(0xAAFFFFFF),
      );
    }

    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ClayGamepadPainter oldDelegate) => false;
}

/// Pure vector 3D glowing golden lightbulb with center star matching Concept 1.
class ClayLightbulbIllustration extends StatelessWidget {
  const ClayLightbulbIllustration({this.size = 52, super.key});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size * .96,
        child: const CustomPaint(painter: _ClayLightbulbPainter()),
      );
}

class _ClayLightbulbPainter extends CustomPainter {
  const _ClayLightbulbPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 100;
    final sy = size.height / 96;
    canvas.save();
    canvas.scale(sx, sy);

    // Soft warm amber glow halo behind bulb
    canvas.drawCircle(
      const Offset(47, 44),
      36,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x55FFD45C), Color(0x00FFD45C)],
        ).createShader(Rect.fromCircle(center: const Offset(47, 44), radius: 36)),
    );

    // Golden playful sparks top-right
    final spark = Paint()
      ..color = const Color(0xFFF2BC57)
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(66, 12), const Offset(71, 3), spark);
    canvas.drawLine(const Offset(76, 20), const Offset(86, 13), spark);
    canvas.drawLine(const Offset(80, 31), const Offset(90, 30), spark);

    // Ground shadow under base
    canvas.drawOval(
      const Rect.fromLTWH(28, 80, 40, 10),
      Paint()
        ..color = const Color(0x30A67838)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    // Slight jaunty tilt matching mockup
    canvas.save();
    canvas.translate(48, 52);
    canvas.rotate(-0.14);
    canvas.translate(-48, -52);

    // 3D screw base contact tip
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(40, 77, 16, 7),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFB5A798),
    );

    // 3D screw base cylinder with 2 soft ridges
    final baseRect = const Rect.fromLTWH(35, 65, 26, 14);
    canvas.drawRRect(
      RRect.fromRectAndRadius(baseRect, const Radius.circular(5)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFFC9BCB0), Color(0xFFECE4DC), Color(0xFFBBAEA2)],
        ).createShader(baseRect),
    );
    final groove = Paint()
      ..color = const Color(0x668C7D6E)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(36.5, 70), const Offset(59.5, 70), groove);
    canvas.drawLine(const Offset(37.5, 75), const Offset(58.5, 75), groove);

    // Plump glass bulb silhouette
    final bulb = Path()
      ..moveTo(35, 65)
      ..cubicTo(35, 57, 21, 51, 21, 36)
      ..cubicTo(21, 20, 33, 10, 48, 10)
      ..cubicTo(63, 10, 75, 20, 75, 36)
      ..cubicTo(75, 51, 61, 57, 61, 65)
      ..close();

    // Main luminous 3D golden fill
    canvas.drawPath(
      bulb,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.28, -0.32),
          radius: 0.95,
          colors: [
            Color(0xFFFFF8C4),
            Color(0xFFFFD863),
            Color(0xFFF9B12E),
            Color(0xFFE79522),
          ],
          stops: [0.0, 0.38, 0.78, 1.0],
        ).createShader(const Rect.fromLTWH(20, 10, 56, 58)),
    );

    // Glossy specular crescent top-left
    canvas.drawPath(
      Path()
        ..moveTo(29, 34)
        ..cubicTo(29, 23, 36, 17, 45, 16),
      Paint()
        ..color = const Color(0xBBFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
    );

    // Glowing cream 5-point star inside bulb
    final star = _starPath(const Offset(48, 37), 13.5, 6.8);
    canvas.drawPath(
      star,
      Paint()
        ..color = const Color(0x88FFFCE0)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(
      star,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFFFF), Color(0xFFFFF3CC)],
        ).createShader(Rect.fromCircle(center: const Offset(48, 37), radius: 14)),
    );

    canvas.restore();
    canvas.restore();
  }

  Path _starPath(Offset center, double outerR, double innerR) {
    final path = Path();
    const points = 5;
    for (var i = 0; i < points * 2; i++) {
      final radius = i.isEven ? outerR : innerR;
      final angle = -math.pi / 2 + i * math.pi / points;
      final pt = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant _ClayLightbulbPainter oldDelegate) => false;
}
