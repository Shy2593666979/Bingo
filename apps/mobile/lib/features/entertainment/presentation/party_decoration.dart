import 'dart:math' as math;

import 'package:flutter/material.dart';

enum PartyDecorationKind { truth, wolf, confetti, resume }

/// Hand-drawn 3D matte-clay tabletop illustrations (pure Flutter paths, no bitmaps).
/// Proportions, angles, lighting and clay bevels are crafted to match Concept 3B.
class PartyDecoration extends StatelessWidget {
  const PartyDecoration(this.kind, {super.key, this.width, this.height});
  final PartyDecorationKind kind;
  final double? width, height;

  @override
  Widget build(BuildContext context) => SizedBox(
      width: width,
      height: height,
      child: CustomPaint(painter: PartyDecorationPainter(kind)));
}

class PartyDecorationPainter extends CustomPainter {
  const PartyDecorationPainter(this.kind);
  final PartyDecorationKind kind;

  // Design space = the 1024px reference art, cropped to its content box.
  static const _truthBox = Rect.fromLTRB(88, 76, 926, 940);
  static const _wolfBox = Rect.fromLTRB(70, 39, 952, 991);

  @override
  void paint(Canvas canvas, Size size) {
    final box = switch (kind) {
      PartyDecorationKind.truth => _truthBox,
      PartyDecorationKind.wolf => _wolfBox,
      PartyDecorationKind.confetti => const Rect.fromLTWH(0, 0, 64, 64),
      PartyDecorationKind.resume => const Rect.fromLTWH(0, 0, 56, 56),
    };
    canvas.save();
    canvas.scale(size.width / box.width, size.height / box.height);
    canvas.translate(-box.left, -box.top);
    switch (kind) {
      case PartyDecorationKind.truth:
        _truth(canvas);
      case PartyDecorationKind.wolf:
        _wolf(canvas);
      case PartyDecorationKind.confetti:
        _confetti(canvas);
      case PartyDecorationKind.resume:
        _resume(canvas);
    }
    canvas.restore();
  }

  // ───────────────────────── 3D matte-clay primitives ─────────────────────────

  Paint _blur(Color color, double sigma) => Paint()
    ..color = color
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);

  /// Deterministic subpixel clay pores. Geometry only, never a texture image.
  /// The caller clips to the sculpted face so pores cannot cross its silhouette.
  void _grain(Canvas c, Rect bounds) {
    if (bounds.shortestSide < 150) return;
    var seed = 731;
    double next() {
      seed = (1664525 * seed + 1013904223) & 0xffffffff;
      return seed / 4294967296;
    }

    final pen = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < 650; i++) {
      final x = bounds.left + next() * bounds.width;
      final y = bounds.top + next() * bounds.height;
      final length = 1.2 + next() * 3.2;
      pen
        ..color = i.isEven ? const Color(0x0DFFFFFF) : const Color(0x078A613D)
        ..strokeWidth = .65;
      c.drawLine(Offset(x, y), Offset(x + length, y - length * .3), pen);
    }
  }

  /// Thick pillowed clay tile (playing / identity card) in local centred coords.
  void _slab(
    Canvas c, {
    required Offset center,
    required Size size,
    required double angle,
    required void Function(Canvas c) emblem,
    double radius = 58,
    double thickness = 9,
    Color top = const Color(0xFFFFF6EA),
    Color mid = const Color(0xFFFBE7CE),
    Color bottom = const Color(0xFFF2D0AE),
    Color rimLight = const Color(0xFFE5C097),
    Color rimDark = const Color(0xFFD7AE84),
    Color shadow = const Color(0x3A8E4C20),
  }) {
    c.save();
    c.translate(center.dx, center.dy);
    c.rotate(angle);
    final rect = Rect.fromCenter(
        center: Offset.zero, width: size.width, height: size.height);
    final face = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    // 1. Soft multi-stage studio shadow (ambient + close contact).
    c.drawRRect(face.shift(const Offset(10, 32)), _blur(shadow, 26));
    c.drawRRect(
      face.shift(const Offset(4, 18)),
      _blur(shadow.withValues(alpha: shadow.a * 0.72), 10),
    );

    // 2. Extruded clay edge thickness with warm curved side-wall lighting.
    final bodyRect = rect.shift(Offset(0, thickness));
    final bodyRRect = face.shift(Offset(0, thickness));
    c.drawRRect(
      bodyRRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [rimLight, Color.lerp(rimLight, rimDark, .55)!, rimDark],
          stops: const [0, .58, 1],
        ).createShader(bodyRect),
    );

    // 3. Main top clay face with pillowed warm gradient.
    c.drawRRect(
      face,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [top, mid, bottom],
          stops: const [0, .55, 1],
        ).createShader(rect),
    );

    // 4. Clipped soft 3D pillow bevel (bright upper-left rim + shaded lower-right cushion).
    c.save();
    c.clipRRect(face);
    // Soft bottom-right internal rounding shadow
    c.drawRRect(
      face.shift(const Offset(-10, -12)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 26
        ..color = rimDark.withValues(alpha: 0.34)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    // Bright soft creamy upper-left cushion highlight
    c.drawRRect(
      face.shift(const Offset(10, 10)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 20
        ..color = Colors.white.withValues(alpha: 0.86)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    // Delicate specular inner edge
    c.drawRRect(
      face.deflate(2.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.85),
            Colors.white.withValues(alpha: 0.0),
            rimDark.withValues(alpha: 0.25),
          ],
          stops: const [0, .5, 1],
        ).createShader(rect),
    );
    _grain(c, rect);
    c.restore();

    emblem(c);
    c.restore();
  }

  /// Soft 3D puffed matte-clay relief: no harsh 2D lip outlines — uses soft contact
  /// shadow, gentle extruded base, radial dome shading, and clipped inner pillow bevels.
  void _relief(
    Canvas c,
    Path p,
    Rect bounds,
    List<Color> body, {
    Color lip = const Color(0xFFB8452A),
    double lift = 10,
    double gloss = .34,
    double roundEdge = 0,
    Color shadow = const Color(0x428A3A1E),
    Alignment lightCenter = const Alignment(-.38, -.46),
  }) {
    final dim = bounds.shortestSide.clamp(12.0, 600.0);

    // 1. Soft studio drop shadow + closer contact shadow
    c.drawPath(
      p.shift(Offset(lift * .45, lift * 1.65)),
      _blur(shadow, (lift * 1.15).clamp(3.0, 24.0)),
    );
    c.drawPath(
      p.shift(Offset(lift * .15, lift * .85)),
      _blur(shadow.withValues(alpha: shadow.a * 0.75),
          (lift * .5).clamp(1.5, 10.0)),
    );

    // 2. Smooth clay underside thickness (slightly smaller offset for soft bevel)
    final lipPath = p.shift(Offset(lift * .10, lift * .60));
    c.drawPath(lipPath, Paint()..color = Color.lerp(lip, body[1], .4)!);
    if (roundEdge > 0) {
      c.drawPath(
        lipPath,
        Paint()
          ..color = lip
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = roundEdge,
      );
    }

    // 3. Main radial dome body
    final bodyShader = RadialGradient(
      center: lightCenter,
      radius: 1.18,
      colors: body,
      stops: body.length == 3 ? const [0.0, 0.56, 1.0] : null,
    ).createShader(bounds);
    c.drawPath(p, Paint()..shader = bodyShader);
    if (roundEdge > 0) {
      c.drawPath(
        p,
        Paint()
          ..shader = bodyShader
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = roundEdge,
      );
    }

    // 4. Clipped inner 3D pillow shading (gives true puffed matte-clay volume without dark rings!)
    c.save();
    c.clipPath(p);
    // Warm soft shaded under-curve on bottom-right
    c.drawPath(
      p.shift(Offset(-dim * .06, -dim * .07)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = dim * .15
        ..color = lip.withValues(alpha: 0.24)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, dim * .08),
    );
    // Soft luminous rim on upper-left
    c.drawPath(
      p.shift(Offset(dim * .05, dim * .055)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = dim * .10
        ..color = Colors.white.withValues(alpha: gloss * 1.05)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, dim * .06),
    );
    // Subtle satin dome gloss patch
    c.drawOval(
      Rect.fromLTWH(
        bounds.left + bounds.width * .14,
        bounds.top + bounds.height * .09,
        bounds.width * .36,
        bounds.height * .18,
      ),
      Paint()
        ..color = Colors.white.withValues(alpha: gloss * 0.72)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, dim * .068),
    );
    _grain(c, bounds);
    c.restore();
  }

  /// Plump, upright softly-rounded clay heart matching Concept 3B's proportions.
  Path _heartPath(double w) {
    final s = w / 40;
    return Path()
      ..moveTo(0, 18.2 * s)
      ..cubicTo(-6.2 * s, 13.8 * s, -20.5 * s, 4.6 * s, -19.6 * s, -7.2 * s)
      ..cubicTo(-18.8 * s, -17.2 * s, -8.2 * s, -21.2 * s, -2.2 * s, -11.8 * s)
      ..quadraticBezierTo(0, -8.8 * s, 2.2 * s, -11.8 * s)
      ..cubicTo(8.2 * s, -21.2 * s, 18.8 * s, -17.2 * s, 19.6 * s, -7.2 * s)
      ..cubicTo(20.5 * s, 4.6 * s, 6.2 * s, 13.8 * s, 0, 18.2 * s)
      ..close();
  }

  void _heart(Canvas c, Offset at, double w,
      {List<Color>? body,
      Color lip = const Color(0xFFB33920),
      double lift = 10,
      double gloss = .36}) {
    c.save();
    c.translate(at.dx, at.dy);
    final p = _heartPath(w);
    _relief(
      c,
      p,
      p.getBounds(),
      body ?? const [Color(0xFFFF9C7B), Color(0xFFE75A3B), Color(0xFFC33F24)],
      lip: lip,
      lift: lift,
      gloss: gloss,
    );
    c.restore();
  }

  /// Softly puffed 3D clay question mark matching Concept 3B's compact golden hook.
  void _question(Canvas c, Offset at, double h) {
    c.save();
    c.translate(at.dx, at.dy);
    final s = h / 46;
    c.scale(s);

    final hook = Path()
      ..moveTo(-9.2, -9.8)
      ..cubicTo(-9.2, -22.2, 11.4, -22.2, 11.4, -10.2)
      ..cubicTo(11.4, -1.8, 1.8, -0.8, 0.4, 7.6);
    const stroke = 8.4;
    const dotCenter = Offset(0.0, 19.0);
    const dotR = 4.35;

    Paint strokePaint(Color col, {double w = stroke}) => Paint()
      ..color = col
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // 1. Soft studio drop shadow
    c.drawPath(
      hook.shift(const Offset(1.0, 2.8)),
      strokePaint(const Color(0x389C5214))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.8),
    );
    c.drawCircle(
      dotCenter + const Offset(1.0, 2.8),
      dotR + 0.3,
      _blur(const Color(0x389C5214), 2.5),
    );

    // 2. Soft underside thickness
    c.drawPath(
      hook.shift(const Offset(0.18, .6)),
      strokePaint(const Color(0xFFDC8B26)),
    );
    c.drawCircle(
      dotCenter + const Offset(0.18, .6),
      dotR,
      Paint()..color = const Color(0xFFDC8B26),
    );

    // 3. Main warm honey-amber clay body
    final grad = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFFD878), Color(0xFFF59F2B), Color(0xFFDD7B18)],
      stops: [0.0, 0.55, 1.0],
    ).createShader(const Rect.fromLTWH(-15, -24, 30, 48));

    c.drawPath(hook, strokePaint(Colors.white)..shader = grad);
    c.drawCircle(
      dotCenter,
      dotR,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.35, -.4),
          radius: 1.0,
          colors: [Color(0xFFFFDE88), Color(0xFFF49D28), Color(0xFFD57214)],
        ).createShader(Rect.fromCircle(center: dotCenter, radius: dotR)),
    );

    // 4. Soft satin clay highlight ridge along the tube
    c.drawPath(
      hook.shift(const Offset(-0.95, -1.15)),
      strokePaint(Colors.white.withValues(alpha: .42), w: 2.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.1),
    );
    c.drawCircle(
      dotCenter + const Offset(-1.1, -1.2),
      1.4,
      Paint()
        ..color = Colors.white.withValues(alpha: .5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .8),
    );
    c.restore();
  }

  /// Chubby, puffed 4-point clay sparkle star (warm golden gumdrop).
  void _star4(Canvas c, Offset at, double r,
      {List<Color> body = const [
        Color(0xFFFFF090),
        Color(0xFFFDBE34),
        Color(0xFFE68B14),
      ],
      Color lip = const Color(0xFFC9720D)}) {
    c.save();
    c.translate(at.dx, at.dy);
    final p = Path()
      ..moveTo(0, -r)
      ..cubicTo(r * .20, -r, r * .12, -r * .50, r * .32, -r * .32)
      ..cubicTo(r * .50, -r * .12, r, -r * .20, r, 0)
      ..cubicTo(r, r * .20, r * .50, r * .12, r * .32, r * .32)
      ..cubicTo(r * .12, r * .50, r * .20, r, 0, r)
      ..cubicTo(-r * .20, r, -r * .12, r * .50, -r * .32, r * .32)
      ..cubicTo(-r * .50, r * .12, -r, r * .20, -r, 0)
      ..cubicTo(-r, -r * .20, -r * .50, -r * .12, -r * .32, -r * .32)
      ..cubicTo(-r * .12, -r * .50, -r * .20, -r, 0, -r)
      ..close();
    _relief(
      c,
      p,
      Rect.fromCircle(center: Offset.zero, radius: r),
      body,
      lip: lip,
      lift: r * .11,
      gloss: .38,
      roundEdge: 0,
      shadow: const Color(0x369C5D10),
    );
    c.restore();
  }

  /// Sculpted 3D clay accent sparks (slim tapered pills with soft highlight).
  void _sparks(
      Canvas c, List<(Offset, Offset)> lines, Color color, double width) {
    final dark = Color.lerp(color, const Color(0xFF8C3110), .30)!;
    final bright = Color.lerp(color, const Color(0xFFFFE0B8), .35)!;
    for (final (a, b) in lines) {
      // Soft shadow
      c.drawLine(
        a + Offset(width * .08, width * .32),
        b + Offset(width * .08, width * .32),
        Paint()
          ..color = dark.withValues(alpha: .28)
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, width * .24),
      );
      // Clay underside
      c.drawLine(
        a + Offset(0, width * .14),
        b + Offset(0, width * .14),
        Paint()
          ..color = dark
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
      // Main body
      c.drawLine(
        a,
        b,
        Paint()
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [bright, color, Color.lerp(color, dark, .45)!],
            stops: const [0, .48, 1],
          ).createShader(Rect.fromPoints(a, b).inflate(width)),
      );
      // Soft top sheen
      c.drawLine(
        a + Offset(-width * .08, -width * .14),
        b + Offset(-width * .08, -width * .14),
        Paint()
          ..color = Colors.white.withValues(alpha: .36)
          ..strokeWidth = width * .26
          ..strokeCap = StrokeCap.round
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, width * .12),
      );
    }
  }

  // ───────────────────────── 真心话 ─────────────────────────

  void _truth(Canvas c) {
    // Slimmer, crisp coral-orange sparks matching Concept 3B top-right
    _sparks(
      c,
      const [
        (Offset(748, 174), Offset(784, 92)),
        (Offset(788, 206), Offset(858, 144)),
        (Offset(808, 256), Offset(892, 232)),
      ],
      const Color(0xFFEE683D),
      26,
    );

    // Back-left clay card + plump coral heart (locked right onto ref overlay!)
    _slab(
      c,
      center: const Offset(373, 442),
      size: const Size(412, 520),
      angle: -.33,
      radius: 56,
      thickness: 9,
      emblem: (cc) => _heart(cc, const Offset(-12, -20), 266, lift: 9),
    );

    // Front-right clay card + compact golden question mark
    _slab(
      c,
      center: const Offset(636, 606),
      size: const Size(406, 554),
      angle: .33,
      radius: 56,
      thickness: 9,
      emblem: (cc) => _question(cc, const Offset(6, -12), 312),
    );

    // Small plump peach clay heart, lower-left
    c.save();
    c.translate(192, 790);
    c.rotate(-.24);
    _heart(
      c,
      Offset.zero,
      144,
      body: const [Color(0xFFFFEFE5), Color(0xFFFAC6AC), Color(0xFFEDA283)],
      lip: const Color(0xFFD6896C),
      lift: 7,
      gloss: .42,
    );
    c.restore();
  }

  // ───────────────────────── 狼人杀 ─────────────────────────

  Path _croissantMoon() {
    return Path()
      ..moveTo(310, 152)
      ..cubicTo(253, 147, 318, 90, 397, 80)
      ..cubicTo(565, 57, 697, 189, 667, 335)
      ..cubicTo(649, 452, 563, 505, 456, 520)
      ..cubicTo(340, 545, 221, 486, 189, 391)
      ..cubicTo(173, 347, 188, 340, 218, 355)
      ..cubicTo(313, 400, 411, 325, 410, 257)
      ..cubicTo(413, 213, 367, 168, 310, 152)
      ..close();
  }

  void _moon(Canvas c) {
    final moon = _croissantMoon();
    final b = moon.getBounds();
    // Warm sunlit halo behind the moon
    c.drawCircle(
      b.center,
      b.shortestSide * .78,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x52FFE480), Color(0x00FFE480)],
        ).createShader(
            Rect.fromCircle(center: b.center, radius: b.shortestSide * .78)),
    );
    _relief(
      c,
      moon,
      b,
      const [Color(0xFFFFEE8C), Color(0xFFFDBE36), Color(0xFFE78E16)],
      lip: const Color(0xFFCD770D),
      lift: 12,
      gloss: .34,
      roundEdge: 8,
      shadow: const Color(0x369A5A12),
      lightCenter: const Alignment(-.18, -.42),
    );
  }

  /// Cute sculpted 3D fox/wolf masquerade mask matching Concept 3B:
  /// upright softly rounded ears, fluffy cheek curves, prominent cute snout,
  /// warm cream almond eye cutouts with soft inner shadow, and subtle inner ear hollows.
  void _wolfMask(Canvas c, Offset at, double w) {
    c.save();
    c.translate(at.dx, at.dy);
    final s = w / 36.0;
    c.scale(s);

    // Outer cute fox/wolf silhouette (symmetric, smooth curves, distinct rounded snout)
    final outer = Path()
      ..moveTo(0, 16.4) // rounded nose bottom tip
      ..cubicTo(-3.4, 16.4, -4.6, 13.8, -6.2, 11.6)
      ..cubicTo(-10.8, 10.6, -15.2, 8.6, -17.4, 4.8) // lower fluffy cheek
      ..cubicTo(-18.6, 2.8, -16.8, 1.4, -15.2, 0.8) // cheek notch
      ..cubicTo(-17.8, -1.6, -17.6, -5.0, -14.8, -7.2) // upper cheek fluff
      ..cubicTo(-15.0, -11.4, -14.4, -15.8, -12.8, -18.2) // outer ear edge
      ..cubicTo(-11.8, -19.8, -9.8, -19.2, -8.4, -17.4) // soft ear tip
      ..cubicTo(-6.2, -14.8, -4.2, -12.0, -2.4, -10.8) // inner ear slope
      ..quadraticBezierTo(0, -11.6, 2.4, -10.8) // forehead crown
      ..cubicTo(4.2, -12.0, 6.2, -14.8, 8.4, -17.4)
      ..cubicTo(9.8, -19.2, 11.8, -19.8, 12.8, -18.2)
      ..cubicTo(14.4, -15.8, 15.0, -11.4, 14.8, -7.2)
      ..cubicTo(17.6, -5.0, 17.8, -1.6, 15.2, 0.8)
      ..cubicTo(16.8, 1.4, 18.6, 2.8, 17.4, 4.8)
      ..cubicTo(15.2, 8.6, 10.8, 10.6, 6.2, 11.6)
      ..cubicTo(4.6, 13.8, 3.4, 16.4, 0, 16.4)
      ..close();

    // Larger, expressive slanted almond eye cutouts matching Concept 3B
    final eyeL = Path()
      ..moveTo(-13, 1)
      ..cubicTo(-9, -1, -5, 0, -3, 5)
      ..cubicTo(-7, 6, -11, 5, -13, 1)
      ..close();
    final eyeR = Path()
      ..moveTo(13, 1)
      ..cubicTo(9, -1, 5, 0, 3, 5)
      ..cubicTo(7, 6, 11, 5, 13, 1)
      ..close();

    final mask = Path.combine(
      PathOperation.difference,
      Path.combine(PathOperation.difference, outer, eyeL),
      eyeR,
    );

    _relief(
      c,
      mask,
      mask.getBounds(),
      const [Color(0xFFEE8E5E), Color(0xFFD2673B), Color(0xFFB04923)],
      lip: const Color(0xFF933A19),
      lift: 1.35,
      gloss: .28,
      shadow: const Color(0x3E7A3014),
    );

    // Subtle recessed darker inner-ear hollows for sculpted clay depth
    for (final sign in [-1.0, 1.0]) {
      final earHollow = Path()
        ..moveTo(sign * 11.4, -14.8)
        ..cubicTo(sign * 12.2, -11.4, sign * 11.6, -8.4, sign * 9.8, -7.2)
        ..cubicTo(sign * 8.2, -8.4, sign * 7.8, -11.2, sign * 9.8, -14.4)
        ..quadraticBezierTo(sign * 10.8, -15.8, sign * 11.4, -14.8)
        ..close();
      c.drawPath(
        earHollow,
        Paint()
          ..color = const Color(0x488A3316)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .9),
      );
    }

    // Softly puffed 3D nose-bridge & snout highlight
    c.drawOval(
      const Rect.fromLTRB(-2.6, 1.5, 2.6, 12.8),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x44FFD6B8), Color(0x24FFFFFF), Color(0x00FFFFFF)],
        ).createShader(const Rect.fromLTRB(-2.6, 1.5, 2.6, 12.8))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.0),
    );
    // Cute soft nose tip puff
    c.drawOval(
      const Rect.fromLTRB(-3.4, 9.8, 3.4, 15.2),
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.2, -.35),
          radius: .9,
          colors: [Color(0x66FFBFA0), Color(0x00CD653A)],
        ).createShader(const Rect.fromLTRB(-3.4, 9.8, 3.4, 15.2)),
    );

    c.restore();
  }

  void _woodenStool(Canvas c) {
    c.save();
    c.translate(0, -40);
    const topC = Offset(512, 772);
    const rx = 480.0, ry = 94.0;
    const rimH = 62.0;

    // 1. Two slightly angled, gently tapered wooden stool legs
    for (final (x, tilt) in [(186.0, 0.11), (838.0, -0.11)]) {
      c.save();
      c.translate(x, 858);
      c.rotate(tilt);
      final legPath = Path()
        ..moveTo(-50, -34)
        ..lineTo(50, -34)
        ..lineTo(44, 108)
        ..quadraticBezierTo(42, 128, 18, 128)
        ..lineTo(-18, 128)
        ..quadraticBezierTo(-42, 128, -44, 108)
        ..close();
      // Soft floor shadow under leg
      c.drawOval(
        const Rect.fromLTRB(-46, 114, 46, 136),
        _blur(const Color(0x326E3810), 12),
      );
      c.drawPath(
        legPath,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              Color(0xFFF2B272),
              Color(0xFFDF9350),
              Color(0xFFBE7235),
            ],
            stops: [0, .52, 1],
          ).createShader(const Rect.fromLTRB(-50, -34, 50, 128)),
      );
      // Cast shadow from tabletop overhang onto top of leg
      c.save();
      c.clipPath(legPath);
      c.drawRect(
        const Rect.fromLTRB(-55, -36, 55, 22),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x66783C12), Color(0x00783C12)],
          ).createShader(const Rect.fromLTRB(-55, -36, 55, 22)),
      );
      c.restore();
      c.restore();
    }

    // 2. Rounded wooden tabletop thick side rim
    final rimPath = Path()
      ..addOval(Rect.fromCenter(
          center: topC.translate(0, rimH), width: rx * 2, height: ry * 2))
      ..addRect(
          Rect.fromLTRB(topC.dx - rx, topC.dy, topC.dx + rx, topC.dy + rimH));
    c.drawPath(
      rimPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0xFFDE8E4B),
            Color(0xFFE79955),
            Color(0xFFD27F3E),
            Color(0xFFB8682D),
          ],
          stops: [0.0, 0.28, 0.72, 1.0],
        ).createShader(rimPath.getBounds()),
    );
    // Subtle lower rim darkening + horizontal wood-grain lines
    c.save();
    c.clipPath(rimPath);
    c.drawRect(
      Rect.fromLTRB(
          topC.dx - rx, topC.dy + 36, topC.dx + rx, topC.dy + rimH + ry),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00804014), Color(0x3D7A3910)],
        ).createShader(Rect.fromLTRB(
            topC.dx - rx, topC.dy + 36, topC.dx + rx, topC.dy + rimH + ry)),
    );
    for (final dy in [24.0, 44.0]) {
      c.drawOval(
        Rect.fromCenter(
            center: topC.translate(0, dy), width: rx * 1.98, height: ry * 1.96),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5
          ..color = const Color(0x22844214),
      );
    }
    c.restore();

    // 3. Sunlit wooden tabletop surface
    final topRect =
        Rect.fromCenter(center: topC, width: rx * 2, height: ry * 2);
    c.drawOval(
      topRect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.35, -.35),
          radius: 1.25,
          colors: [Color(0xFFFCD098), Color(0xFFF0A45E), Color(0xFFDF8A43)],
          stops: [0, .52, 1],
        ).createShader(topRect),
    );
    // Subtle wood-grain arcs + sunlit front edge bevel
    c.save();
    c.clipPath(Path()..addOval(topRect));
    for (var i = 0; i < 34; i++) {
      final y = topRect.top + i * topRect.height / 33;
      final bend = math.sin(i * 1.7) * 6;
      c.drawPath(
        Path()
          ..moveTo(topRect.left, y)
          ..cubicTo(topRect.left + 210, y + bend, topRect.right - 180,
              y - bend * .6, topRect.right, y + 2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = i.isEven ? 1.8 : 1.1
          ..color =
              i.isEven ? const Color(0x0A9C511B) : const Color(0x12FFE6BB),
      );
    }
    c.restore();

    // Soft sunlit highlight around the top edge of the tabletop
    c.drawOval(
      topRect.deflate(5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4)
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: .58),
            Colors.white.withValues(alpha: .15),
            const Color(0x28A0541C),
          ],
          stops: const [0, .55, 1],
        ).createShader(topRect),
    );

    // Rich grounded contact shadows where both cards rest on the wooden surface
    c.drawOval(
      const Rect.fromLTWH(280, 760, 480, 56),
      _blur(const Color(0x527B3B0C), 20),
    );
    c.drawOval(
      const Rect.fromLTWH(310, 768, 300, 34),
      _blur(const Color(0x5A6B3008), 9),
    );
    c.restore();
  }

  void _wolf(Canvas c) {
    // Slimmer bright orange sparks matching Concept 3B top-right
    _sparks(
      c,
      const [
        (Offset(708, 134), Offset(742, 62)),
        (Offset(748, 166), Offset(816, 108)),
        (Offset(778, 212), Offset(856, 192)),
      ],
      const Color(0xFFF37F28),
      24,
    );
    // Two chubby golden clay stars
    _star4(c, const Offset(176, 232), 54);
    _star4(c, const Offset(838, 326), 50);

    // Glowing butter-gold croissant moon
    c.save();
    c.translate(405, 280);
    c.scale(.80);
    c.translate(-430, -300);
    _moon(c);
    c.restore();

    // Warm wooden stool tabletop + tapered legs
    _woodenStool(c);

    // Back-right card: golden mini crescent (tilted bowl) + mini star
    _slab(
      c,
      center: const Offset(700, 556),
      size: const Size(262, 378),
      angle: .30,
      radius: 44,
      thickness: 8,
      top: const Color(0xFFFFEFCA),
      mid: const Color(0xFFF7DEA4),
      bottom: const Color(0xFFEBCA85),
      rimLight: const Color(0xFFD8AB62),
      rimDark: const Color(0xFFB5833E),
      emblem: (cc) {
        final m = Path.combine(
          PathOperation.difference,
          Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 66)),
          Path()
            ..addOval(
                Rect.fromCircle(center: const Offset(-26, -30), radius: 52)),
        );
        cc.save();
        cc.translate(16, -42);
        _relief(
          cc,
          m,
          m.getBounds(),
          const [Color(0xFFFFF090), Color(0xFFFDBE34), Color(0xFFE68B14)],
          lip: const Color(0xFFC9720D),
          lift: 6,
          gloss: .34,
          roundEdge: 8,
        );
        cc.restore();
        _star4(cc, const Offset(14, 74), 36);
      },
    );

    // Front-left card: sculpted terracotta fox/wolf masquerade mask
    _slab(
      c,
      center: const Offset(435, 564),
      size: const Size(288, 396),
      angle: -.235,
      radius: 44,
      thickness: 8,
      top: const Color(0xFFFFF4DC),
      mid: const Color(0xFFFAE3BC),
      bottom: const Color(0xFFF0CC98),
      rimLight: const Color(0xFFDCB479),
      rimDark: const Color(0xFFB98A4E),
      emblem: (cc) => _wolfMask(cc, const Offset(0, -10), 226),
    );
  }

  // ───────────────────────── small variants ─────────────────────────

  void _resume(Canvas c) {
    _slab(
      c,
      center: const Offset(22, 29),
      size: const Size(24, 32),
      angle: -.22,
      radius: 5,
      thickness: 2.5,
      emblem: (cc) => _heart(cc, const Offset(0, 0), 13, lift: 1),
    );
    _slab(
      c,
      center: const Offset(36, 30),
      size: const Size(24, 32),
      angle: .18,
      radius: 5,
      thickness: 2.5,
      emblem: (cc) => _question(cc, const Offset(0, 0), 16),
    );
  }

  void _confetti(Canvas c) {
    _star4(c, const Offset(22, 20), 9,
        body: const [Color(0xFFFFC59F), Color(0xFFE77856), Color(0xFFD96141)],
        lip: const Color(0xFFB84A2E));
    _star4(c, const Offset(44, 36), 11);
    _heart(c, const Offset(24, 46), 14,
        body: const [Color(0xFFFFE9DD), Color(0xFFFAC3A8), Color(0xFFEFA588)],
        lip: const Color(0xFFE29C80),
        lift: 1);
  }

  @override
  bool shouldRepaint(covariant PartyDecorationPainter oldDelegate) =>
      oldDelegate.kind != kind;
}

// Keeps `math` referenced for future angle helpers without lint noise.
// ignore: unused_element
double _deg(double d) => d * math.pi / 180;
