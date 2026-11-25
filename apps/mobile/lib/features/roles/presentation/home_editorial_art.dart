import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Hand-lettered plump rounded coral "Bingo" wordmark with playful 3-ray sparks.
class BingoEditorialMark extends StatelessWidget {
  const BingoEditorialMark({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Bingo',
      child: const SizedBox(
        width: 118,
        height: 40,
        child: CustomPaint(painter: _BingoWordmarkPainter()),
      ),
    );
  }
}

class _BingoWordmarkPainter extends CustomPainter {
  const _BingoWordmarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 126;
    final sy = size.height / 42;
    canvas.save();
    canvas.scale(sx, sy);

    final stroke = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFE77A57), Color(0xFFD65E3D)],
      ).createShader(const Rect.fromLTWH(0, 0, 114, 42))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final shadow = Paint()
      ..color = const Color(0x22C85636)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2);

    // Build plump, friendly hand-lettered "Bingo" curves
    final letters = Path()
      // B: tilted cozy stem + plump double bellies
      ..moveTo(13, 8.5)
      ..lineTo(8.5, 31.5)
      ..moveTo(12.5, 8.5)
      ..cubicTo(25.5, 6.2, 27.5, 16.5, 12.2, 19.2)
      ..cubicTo(28.5, 18.6, 29.0, 32.2, 8.5, 31.5)
      // i: playful slightly slanted stem
      ..moveTo(35.8, 17.5)
      ..lineTo(33.2, 31.5)
      // n: cozy rounded arch
      ..moveTo(45.5, 17.5)
      ..lineTo(43.2, 31.5)
      ..moveTo(45.0, 21.5)
      ..cubicTo(48.5, 15.2, 58.8, 15.5, 57.6, 23.0)
      ..lineTo(56.0, 31.5)
      // g: plump round bowl + bouncy hooked tail
      ..moveTo(81.5, 18.0)
      ..cubicTo(72.5, 14.5, 65.2, 19.8, 66.2, 26.2)
      ..cubicTo(67.2, 32.0, 76.2, 32.4, 80.2, 26.5)
      ..moveTo(82.4, 17.5)
      ..lineTo(79.2, 33.8)
      ..cubicTo(78.2, 39.2, 70.5, 40.4, 65.5, 37.5)
      // o: chubby slightly tilted oval
      ..moveTo(99.5, 17.2)
      ..cubicTo(92.0, 17.0, 88.2, 22.8, 89.6, 28.0)
      ..cubicTo(91.0, 32.8, 98.8, 33.4, 103.4, 28.8)
      ..cubicTo(107.6, 24.4, 105.5, 17.4, 99.5, 17.2);

    canvas.drawPath(letters.shift(const Offset(0, 1.5)), shadow);
    canvas.drawPath(letters, stroke);

    // Chubby round dot over "i"
    canvas.drawCircle(
      const Offset(37.4, 9.6),
      3.5,
      Paint()..color = const Color(0xFFE16E4C),
    );

    // 3 playful rounded rays floating top-right
    final spark = Paint()
      ..color = const Color(0xFFE67D5B)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(110.5, 8.5), const Offset(113.0, 3.0), spark);
    canvas.drawLine(const Offset(114.5, 12.2), const Offset(121.0, 8.0), spark);
    canvas.drawLine(const Offset(115.5, 17.2), const Offset(122.2, 16.5), spark);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BingoWordmarkPainter oldDelegate) => false;
}

/// Decorative warm coral sparks floating near the companion hero portrait.
class WarmSparksDecoration extends StatelessWidget {
  const WarmSparksDecoration({this.color = const Color(0xFFE47958), super.key});
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 26,
        height: 26,
        child: CustomPaint(
          painter: _SparksPainter(color: color, strokeWidth: 3.1),
        ),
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
    canvas.drawLine(Offset(w * .14, h * .40), Offset(w * .28, h * .06), paint);
    canvas.drawLine(Offset(w * .40, h * .58), Offset(w * .84, h * .26), paint);
    canvas.drawLine(Offset(w * .48, h * .86), Offset(w * .94, h * .80), paint);
  }

  @override
  bool shouldRepaint(covariant _SparksPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}

/// Pure vector 3D clay-sculpted game controller with thick perspective depth.
class ClayGamepadIllustration extends StatelessWidget {
  const ClayGamepadIllustration({this.size = 74, super.key});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size * .90,
        child: const CustomPaint(painter: _ClayGamepadPainter()),
      );
}

class _ClayGamepadPainter extends CustomPainter {
  const _ClayGamepadPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 100;
    final sy = size.height / 90;
    canvas.save();
    canvas.scale(sx, sy);

    // 3 playful coral sparks top-right of controller
    final spark = Paint()
      ..color = const Color(0xFFE37352)
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(55, 13), const Offset(60, 3), spark);
    canvas.drawLine(const Offset(67, 19), const Offset(77, 12), spark);

    // Deep layered warm ambient occlusion shadows resting on card
    canvas.drawOval(
      const Rect.fromLTWH(7, 65, 86, 20),
      Paint()
        ..color = const Color(0x46AD5B3C)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawOval(
      const Rect.fromLTWH(10, 69, 34, 13),
      Paint()
        ..color = const Color(0x42984A2E)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5),
    );
    canvas.drawOval(
      const Rect.fromLTWH(56, 63, 34, 13),
      Paint()
        ..color = const Color(0x3A984A2E)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5),
    );

    // Jaunty 3/4 tilted clay angle matching Concept 1
    canvas.save();
    canvas.translate(50, 50);
    canvas.rotate(-0.19);
    canvas.translate(-50, -50);

    // Plump sculpted gamepad top face with rounded twin grips
    final body = Path()
      ..moveTo(23, 18)
      ..cubicTo(39, 14, 61, 14, 77, 18)
      ..cubicTo(93, 22, 99, 41, 96, 60)
      ..cubicTo(94, 74, 83, 81, 72, 76)
      ..cubicTo(64, 72, 61, 61, 55, 59.5)
      ..cubicTo(51.5, 58.6, 48.5, 58.6, 45, 59.5)
      ..cubicTo(39, 61, 36, 72, 28, 76)
      ..cubicTo(17, 81, 6, 74, 4, 60)
      ..cubicTo(1, 41, 7, 22, 23, 18)
      ..close();

    // Thick extruded 3D clay side wall (creates strong physical thickness!)
    final shell = body.shift(const Offset(1.5, 7.2));
    canvas.drawPath(
      shell.shift(const Offset(0, 3)),
      Paint()
        ..color = const Color(0x389D4E32)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawPath(
      shell,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFE7CEBC),
            Color(0xFFDAB7A0),
            Color(0xFFC59B82),
          ],
        ).createShader(const Rect.fromLTWH(2, 18, 98, 70)),
    );

    // Secondary soft mid-bevel blending wall into top face
    canvas.drawPath(
      body.shift(const Offset(0.7, 3.2)),
      Paint()..color = const Color(0xFFEDD6C5),
    );

    // Main matte-ceramic 3D top face gradient
    canvas.drawPath(
      body,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.28, -0.45),
          radius: 1.05,
          colors: [
            Color(0xFFFFFFFF),
            Color(0xFFFFF5EC),
            Color(0xFFF3DDD0),
            Color(0xFFE3C2AE),
          ],
          stops: [0.0, 0.34, 0.76, 1.0],
        ).createShader(const Rect.fromLTWH(2, 14, 96, 68)),
    );

    // Warm peach bounce light along bottom-right grip curve
    canvas.save();
    canvas.clipPath(body);
    canvas.drawPath(
      Path()
        ..moveTo(64, 72)
        ..quadraticBezierTo(82, 75, 92, 56),
      Paint()
        ..color = const Color(0x55F7B79C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );

    // Soft bright clay specular rim along top shoulder
    canvas.drawPath(
      Path()
        ..moveTo(18, 25)
        ..cubicTo(38, 17, 62, 17, 82, 25),
      Paint()
        ..color = const Color(0xEEFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.6
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2),
    );
    canvas.restore();

    // Left extruded 3D terracotta D-pad (+)
    final dpadH = RRect.fromRectAndRadius(
      const Rect.fromLTWH(15.5, 38.5, 25.5, 9.8),
      const Radius.circular(4.6),
    );
    final dpadV = RRect.fromRectAndRadius(
      const Rect.fromLTWH(23.4, 30.6, 9.8, 25.5),
      const Radius.circular(4.6),
    );
    final dpadShadow = Paint()
      ..color = const Color(0x4D9B3B1E)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
    canvas.drawRRect(dpadH.shift(const Offset(0.5, 3.8)), dpadShadow);
    canvas.drawRRect(dpadV.shift(const Offset(0.5, 3.8)), dpadShadow);

    // Extruded dark coral side wall of D-pad
    final dpadWall = Paint()..color = const Color(0xFFBC482B);
    canvas.drawRRect(dpadH.shift(const Offset(0.4, 2.4)), dpadWall);
    canvas.drawRRect(dpadV.shift(const Offset(0.4, 2.4)), dpadWall);

    final dpadFill = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFF69A7B), Color(0xFFE36846), Color(0xFFD25536)],
      ).createShader(const Rect.fromLTWH(15, 30, 26, 26));
    canvas.drawRRect(dpadH, dpadFill);
    canvas.drawRRect(dpadV, dpadFill);

    // Glossy edge glint on D-pad
    canvas.drawLine(
      const Offset(26.5, 33.5),
      const Offset(29.8, 33.5),
      Paint()
        ..color = const Color(0xAAFFFFFF)
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );

    // Right 4 plump 3D spherical coral buttons
    const buttons = <Offset>[
      Offset(71.5, 33.5), // top
      Offset(81.5, 43.5), // right
      Offset(71.5, 53.5), // bottom
      Offset(61.5, 43.5), // left
    ];
    for (final center in buttons) {
      // Soft ambient shadow
      canvas.drawCircle(
        center.translate(0.5, 3.2),
        5.1,
        Paint()
          ..color = const Color(0x4497381D)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
      );
      // Extruded coral rim
      canvas.drawCircle(
        center.translate(0.3, 1.5),
        4.9,
        Paint()..color = const Color(0xFFBD482B),
      );
      // 3D glossy dome
      canvas.drawCircle(
        center,
        4.8,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.35),
            radius: 0.9,
            colors: const [
              Color(0xFFFAA486),
              Color(0xFFE46847),
              Color(0xFFC84D2E),
            ],
            stops: const [0.0, 0.62, 1.0],
          ).createShader(Rect.fromCircle(center: center, radius: 4.8)),
      );
      // Crisp specular highlight dot
      canvas.drawCircle(
        center.translate(-1.5, -1.5),
        1.4,
        Paint()..color = const Color(0xCCFFFFFF),
      );
    }

    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ClayGamepadPainter oldDelegate) => false;
}

/// Pure vector 3D glowing golden lightbulb with plump rounded star matching Concept 1.
class ClayLightbulbIllustration extends StatelessWidget {
  const ClayLightbulbIllustration({this.size = 74, super.key});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size * .94,
        child: const CustomPaint(painter: _ClayLightbulbPainter()),
      );
}

class _ClayLightbulbPainter extends CustomPainter {
  const _ClayLightbulbPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 100;
    final sy = size.height / 94;
    canvas.save();
    canvas.scale(sx, sy);

    // Wide luminous amber bloom radiating onto card
    canvas.drawCircle(
      const Offset(47, 42),
      46,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x78FFD65A), Color(0x2EFFD65A), Color(0x00FFD65A)],
          stops: [0.0, 0.56, 1.0],
        ).createShader(Rect.fromCircle(center: const Offset(47, 42), radius: 46)),
    );

    // 3 playful golden rays top-right
    final spark = Paint()
      ..color = const Color(0xFFF3B847)
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(71, 13), const Offset(77, 3), spark);
    canvas.drawLine(const Offset(81, 22), const Offset(92, 15), spark);
    canvas.drawLine(const Offset(85, 34), const Offset(95, 33), spark);

    // Ground contact shadow under metallic screw cap
    canvas.drawOval(
      const Rect.fromLTWH(20, 78, 52, 13),
      Paint()
        ..color = const Color(0x469F6E2B)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    // Slight jaunty tilt matching Concept 1
    canvas.save();
    canvas.translate(48, 50);
    canvas.rotate(-0.14);
    canvas.translate(-48, -50);

    // Bottom dark metallic contact nub
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(38, 79, 20, 8),
        const Radius.circular(4.5),
      ),
      Paint()..color = const Color(0xFF9C8E80),
    );

    // 3 sculpted individual metallic screw rings for rich 3D realism
    for (final (y, w) in [(74.5, 28.0), (69.5, 31.0), (64.5, 33.0)]) {
      final rect = Rect.fromLTWH(48 - w / 2, y, w, 6.2);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(3.1)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              Color(0xFFB5A799),
              Color(0xFFF6F0E8),
              Color(0xFFD5C8BC),
              Color(0xFF9E8F82),
            ],
            stops: [0.0, 0.34, 0.70, 1.0],
          ).createShader(rect),
      );
      canvas.drawLine(
        Offset(rect.left + 3, rect.bottom - 0.6),
        Offset(rect.right - 3, rect.bottom - 0.6),
        Paint()
          ..color = const Color(0x55756658)
          ..strokeWidth = 1.2,
      );
    }

    // Extra-plump bulbous glass silhouette filling canvas
    final bulb = Path()
      ..moveTo(31.5, 65.5)
      ..cubicTo(31.5, 56, 13, 50, 13, 33.5)
      ..cubicTo(13, 15, 28.5, 3.5, 48, 3.5)
      ..cubicTo(67.5, 3.5, 83, 15, 83, 33.5)
      ..cubicTo(83, 50, 64.5, 56, 64.5, 65.5)
      ..close();

    // Rich luminous 3D golden glass sphere gradient
    canvas.drawPath(
      bulb,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.24, -0.30),
          radius: 0.98,
          colors: [
            Color(0xFFFFFDE6),
            Color(0xFFFFE06E),
            Color(0xFFFBB32D),
            Color(0xFFE58C1A),
          ],
          stops: [0.0, 0.34, 0.76, 1.0],
        ).createShader(const Rect.fromLTWH(12, 3, 72, 64)),
    );

    // Subtle glowing warm rim bounce at lower bulb curve
    canvas.save();
    canvas.clipPath(bulb);
    canvas.drawPath(
      Path()
        ..moveTo(26, 52)
        ..quadraticBezierTo(48, 64, 70, 52),
      Paint()
        ..color = const Color(0x66FFF8CC)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    // Bold glossy glass specular crescent top-left
    canvas.drawPath(
      Path()
        ..moveTo(22.5, 33)
        ..cubicTo(22.5, 19, 32, 11, 45, 9.5),
      Paint()
        ..color = const Color(0xD8FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.4
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.0),
    );
    canvas.restore();

    // Soft chubby glowing cream 5-point star centered inside bulb
    final star = _roundedStarPath(const Offset(48, 35.5), 18.0, 10.2);
    canvas.drawPath(
      star,
      Paint()
        ..color = const Color(0xAAFFFFEE)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawPath(
      star,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFFFF), Color(0xFFFFF3C6)],
        ).createShader(
            Rect.fromCircle(center: const Offset(48, 35.5), radius: 19)),
    );

    canvas.restore();
    canvas.restore();
  }

  Path _roundedStarPath(Offset center, double outerR, double innerR) {
    const points = 5;
    final vertices = <Offset>[];
    for (var i = 0; i < points * 2; i++) {
      final r = i.isEven ? outerR : innerR;
      final angle = -math.pi / 2 + i * math.pi / points;
      vertices.add(Offset(
        center.dx + r * math.cos(angle),
        center.dy + r * math.sin(angle),
      ));
    }
    final path = Path();
    for (var i = 0; i < vertices.length; i++) {
      final prev = vertices[(i - 1 + vertices.length) % vertices.length];
      final curr = vertices[i];
      final next = vertices[(i + 1) % vertices.length];
      final p1 = Offset.lerp(curr, prev, 0.34)!;
      final p2 = Offset.lerp(curr, next, 0.34)!;
      if (i == 0) {
        path.moveTo(p1.dx, p1.dy);
      } else {
        path.lineTo(p1.dx, p1.dy);
      }
      path.quadraticBezierTo(curr.dx, curr.dy, p2.dx, p2.dy);
    }
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant _ClayLightbulbPainter oldDelegate) => false;
}

/// Unified minimalist rounded editorial navigation icons 1:1 matching Concept 1:
/// 0: Home (plump house with arched doorway), 1: Chat (rounded-rect bubble),
/// 2: Party (twin-grip 4-dot gamepad), 3: Community (large planet + tight ring),
/// 4: Profile (head + closed-bottom rounded torso).
class EditorialNavIcon extends StatelessWidget {
  const EditorialNavIcon({
    required this.slot,
    required this.selected,
    required this.color,
    this.size = 25,
    super.key,
  });

  final int slot;
  final bool selected;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _EditorialNavPainter(
            slot: slot,
            selected: selected,
            color: color,
          ),
        ),
      );
}

class _EditorialNavPainter extends CustomPainter {
  const _EditorialNavPainter({
    required this.slot,
    required this.selected,
    required this.color,
  });

  final int slot;
  final bool selected;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    canvas.save();
    canvas.scale(s, s);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (slot) {
      case 0:
        // Plump rounded house with semicircular arched doorway matching Concept 1
        final house = Path()
          ..moveTo(4.0, 10.7)
          ..quadraticBezierTo(4.0, 9.4, 5.0, 8.6)
          ..lineTo(10.6, 4.1)
          ..quadraticBezierTo(12.0, 3.0, 13.4, 4.1)
          ..lineTo(19.0, 8.6)
          ..quadraticBezierTo(20.0, 9.4, 20.0, 10.7)
          ..lineTo(20.0, 18.2)
          ..quadraticBezierTo(20.0, 20.2, 18.0, 20.2)
          ..lineTo(14.5, 20.2)
          ..lineTo(14.5, 16.4)
          ..arcToPoint(
            const Offset(9.5, 16.4),
            radius: const Radius.circular(2.5),
            clockwise: false,
          )
          ..lineTo(9.5, 20.2)
          ..lineTo(6.0, 20.2)
          ..quadraticBezierTo(4.0, 20.2, 4.0, 18.2)
          ..close();
        if (selected) {
          canvas.drawPath(house, fill);
        }
        canvas.drawPath(house, stroke..strokeWidth = selected ? 1.5 : 2.0);
        break;
      case 1:
        // Clean rounded-rectangle (squircle) speech bubble with bottom-left tail
        final bubble = Path()
          ..moveTo(9.2, 4.5)
          ..lineTo(14.8, 4.5)
          ..cubicTo(19.0, 4.5, 20.5, 6.2, 20.5, 11.0)
          ..cubicTo(20.5, 15.8, 19.0, 17.5, 14.8, 17.5)
          ..lineTo(10.6, 17.5)
          ..lineTo(7.4, 20.2)
          ..quadraticBezierTo(6.7, 20.7, 6.7, 19.8)
          ..lineTo(6.9, 17.3)
          ..cubicTo(4.4, 16.6, 3.5, 14.6, 3.5, 11.0)
          ..cubicTo(3.5, 6.2, 5.0, 4.5, 9.2, 4.5)
          ..close();
        if (selected) {
          canvas.drawPath(bubble, fill);
        }
        canvas.drawPath(bubble, stroke);
        break;
      case 2:
        // Twin-grip ergonomic gamepad with curved top dip, D-pad & 4 diamond dots
        final pad = Path()
          ..moveTo(7.4, 5.8)
          ..cubicTo(9.5, 5.8, 10.6, 6.6, 12.0, 6.6)
          ..cubicTo(13.4, 6.6, 14.5, 5.8, 16.6, 5.8)
          ..cubicTo(19.4, 5.8, 20.7, 8.6, 21.4, 14.6)
          ..cubicTo(21.8, 18.0, 19.8, 19.6, 17.6, 18.4)
          ..cubicTo(16.2, 17.6, 15.4, 16.0, 13.8, 15.8)
          ..lineTo(10.2, 15.8)
          ..cubicTo(8.6, 16.0, 7.8, 17.6, 6.4, 18.4)
          ..cubicTo(4.2, 19.6, 2.2, 18.0, 2.6, 14.6)
          ..cubicTo(3.3, 8.6, 4.6, 5.8, 7.4, 5.8)
          ..close();
        if (selected) {
          canvas.drawPath(pad, fill);
        }
        canvas.drawPath(pad, stroke);
        final detail = Paint()
          ..color = selected ? Colors.white : color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.65
          ..strokeCap = StrokeCap.round;
        // Left D-pad (+)
        canvas.drawLine(const Offset(6.2, 11.2), const Offset(9.4, 11.2), detail);
        canvas.drawLine(const Offset(7.8, 9.6), const Offset(7.8, 12.8), detail);
        // Right 4 tiny diamond dots matching Concept 1
        final dot = Paint()..color = selected ? Colors.white : color;
        canvas.drawCircle(const Offset(16.2, 9.6), 0.9, dot);
        canvas.drawCircle(const Offset(17.8, 11.2), 0.9, dot);
        canvas.drawCircle(const Offset(16.2, 12.8), 0.9, dot);
        canvas.drawCircle(const Offset(14.6, 11.2), 0.9, dot);
        break;
      case 3:
        // Large planet sphere with sleek close-hugging diagonal Saturn ring
        if (selected) {
          canvas.drawCircle(const Offset(12, 12), 7.2, fill);
        }
        canvas.drawCircle(const Offset(12, 12), 7.2, stroke);
        canvas.save();
        canvas.translate(12, 12);
        canvas.rotate(-0.44);
        // Front sweeping arc crossing across the planet
        final frontArc = Path()
          ..moveTo(-10.5, 0.2)
          ..cubicTo(-10.5, 3.6, 10.5, 3.6, 10.5, 0.2);
        canvas.drawPath(frontArc, stroke);
        // Tight back-side ring shoulders tucking behind the planet edge
        final leftShoulder = Path()
          ..moveTo(-10.5, 0.2)
          ..cubicTo(-10.5, -1.6, -8.8, -2.5, -6.9, -2.6);
        final rightShoulder = Path()
          ..moveTo(10.5, 0.2)
          ..cubicTo(10.5, -1.6, 8.8, -2.5, 6.9, -2.6);
        canvas.drawPath(leftShoulder, stroke);
        canvas.drawPath(rightShoulder, stroke);
        canvas.restore();
        break;
      default:
        // Circular head + closed-bottom rounded-dome torso matching Concept 1
        if (selected) {
          canvas.drawCircle(const Offset(12, 7.6), 3.8, fill);
        }
        canvas.drawCircle(const Offset(12, 7.6), 3.8, stroke);
        final torso = Path()
          ..moveTo(7.4, 20.2)
          ..lineTo(16.6, 20.2)
          ..cubicTo(18.2, 20.2, 19.0, 19.2, 18.8, 17.6)
          ..cubicTo(18.4, 14.5, 15.8, 13.2, 12.0, 13.2)
          ..cubicTo(8.2, 13.2, 5.6, 14.5, 5.2, 17.6)
          ..cubicTo(5.0, 19.2, 5.8, 20.2, 7.4, 20.2)
          ..close();
        if (selected) {
          canvas.drawPath(torso, fill);
        }
        canvas.drawPath(torso, stroke);
        break;
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _EditorialNavPainter oldDelegate) =>
      oldDelegate.slot != slot ||
      oldDelegate.selected != selected ||
      oldDelegate.color != color;
}
