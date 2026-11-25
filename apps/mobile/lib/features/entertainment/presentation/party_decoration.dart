import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

enum PartyDecorationKind { truth, wolf, confetti, resume }

/// Decorative artwork drawn with paths and shaders; no raster assets are loaded.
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

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final base = switch (kind) {
      PartyDecorationKind.truth => const Size(160, 149),
      PartyDecorationKind.wolf => const Size(164, 149),
      PartyDecorationKind.confetti => const Size(70, 68),
      PartyDecorationKind.resume => const Size(64, 56),
    };
    canvas.scale(size.width / base.width, size.height / base.height);
    canvas.clipRect(Offset.zero & base);
    // Match the original small artwork's soft edges without loading a bitmap.
    canvas.saveLayer(null,
        Paint()..imageFilter = ui.ImageFilter.blur(sigmaX: .45, sigmaY: .45));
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
    canvas.restore();
  }

  Paint _fill(int color) => Paint()..color = Color(color);
  Paint _line(int color, double width) => Paint()
    ..color = Color(color)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void _heart(Canvas c, Offset center, double size, {bool outline = false}) {
    c.save();
    c.translate(center.dx, center.dy);
    c.scale(size / 32);
    final p = Path()
      ..moveTo(0, 12)
      ..cubicTo(-7, 6, -19, -1, -16, -9)
      ..cubicTo(-13, -18, -3, -17, 0, -10)
      ..cubicTo(4, -18, 14, -18, 17, -9)
      ..cubicTo(20, 0, 7, 9, 0, 12)
      ..close();
    c.drawPath(
        p,
        outline
            ? _line(0xFFE07152, 2.2)
            : (Paint()
              ..shader = const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFF49576), Color(0xFFD96141)])
                  .createShader(const Rect.fromLTWH(-17, -17, 35, 31))));
    c.restore();
  }

  void _question(Canvas c, double x, double y, double scale) {
    c.save();
    c.translate(x, y);
    c.scale(scale);
    final p = Path()
      ..moveTo(-6, -9)
      ..cubicTo(-5, -18, 10, -18, 10, -8)
      ..cubicTo(10, -2, 2, -1, 1, 5);
    c.drawPath(p, _line(0xFFDC6847, 5.3));
    c.drawCircle(const Offset(1, 13), 3.2, _fill(0xFFDC6847));
    c.restore();
  }

  void _card(Canvas c, Offset center, Size size, double angle, bool question) {
    c.save();
    c.translate(center.dx, center.dy);
    c.rotate(angle);
    final rect = Rect.fromCenter(
        center: Offset.zero, width: size.width, height: size.height);
    final r = RRect.fromRectAndRadius(rect, const Radius.circular(5));
    c.drawRRect(
        r.shift(const Offset(0, 3)),
        Paint()
          ..color = const Color(0xFFC9785B).withValues(alpha: .22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    c.drawRRect(
        r,
        Paint()
          ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFFBF7), Color(0xFFFFF5EC)]).createShader(rect));
    c.drawRRect(r, _line(0xFFDA7254, 1.3));
    if (question) {
      _question(c, 0, 0, size.width / 57);
    } else {
      _heart(c, const Offset(0, 1), size.width * .50);
    }
    c.restore();
  }

  void _truth(Canvas c) {
    const rect = Rect.fromLTWH(0, 0, 160, 149);
    c.save();
    c.clipRRect(const BorderRadius.only(
            topRight: Radius.circular(25), bottomRight: Radius.circular(25))
        .toRRect(rect));
    c.drawRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFFDE5F0),
                Color(0xFFFDDDEA),
                Color(0xFFFDE0EA)
              ]).createShader(rect));
    c.drawPath(
        Path()
          ..moveTo(0, 99)
          ..quadraticBezierTo(58, 67, 160, 70)
          ..lineTo(160, 149)
          ..lineTo(0, 149)
          ..close(),
        _fill(0x12EE9FBF));
    c.save();
    c.translate(12, 124);
    c.rotate(-.35);
    _heart(c, Offset.zero, 18, outline: true);
    c.restore();
    _card(c, const Offset(55, 61), const Size(67, 78), -.36, false);
    _card(c, const Offset(102, 80), const Size(59, 81), .28, true);
    final pen = _line(0xFFE86B98, 2.7);
    c.drawLine(const Offset(127, 15), const Offset(126, 23), pen);
    c.drawLine(const Offset(139, 21), const Offset(134, 27), pen);
    c.drawLine(const Offset(145, 32), const Offset(137, 34), pen);
    c.restore();
  }

  void _star(Canvas c, double x, double y, double w, double h, int color) {
    final p = Path()
      ..moveTo(x, y - h)
      ..quadraticBezierTo(x + w * .22, y - h * .2, x + w, y)
      ..quadraticBezierTo(x + w * .22, y + h * .2, x, y + h)
      ..quadraticBezierTo(x - w * .22, y + h * .2, x - w, y)
      ..quadraticBezierTo(x - w * .22, y - h * .2, x, y - h)
      ..close();
    c.drawPath(p, _fill(color));
  }

  void _wolf(Canvas c) {
    const rect = Rect.fromLTWH(0, 0, 164, 149);
    c.save();
    c.clipRRect(const BorderRadius.only(
            topRight: Radius.circular(25), bottomRight: Radius.circular(25))
        .toRRect(rect));
    c.drawRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFFFF0E9),
                Color(0xFFFFF1E9),
                Color(0xFFFFEDE5)
              ]).createShader(rect));
    final moon = Path()
      ..moveTo(79, 12)
      ..cubicTo(112, 0, 135, 34, 111, 61)
      ..cubicTo(98, 77, 80, 73, 65, 57)
      ..cubicTo(96, 65, 109, 30, 79, 12)
      ..close();
    c.drawPath(
        moon,
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFBC892), Color(0xFFFBE6AA)])
              .createShader(const Rect.fromLTWH(65, 10, 58, 60)));
    _star(c, 21, 25, 9, 11, 0xFFFAC88F);
    _star(c, 137, 68, 7, 8, 0xFFFAC88F);
    final clouds = Path()
      ..moveTo(0, 105)
      ..cubicTo(11, 99, 22, 105, 26, 116)
      ..cubicTo(34, 112, 39, 117, 43, 123)
      ..lineTo(113, 123)
      ..cubicTo(117, 113, 126, 108, 134, 110)
      ..cubicTo(140, 89, 157, 92, 164, 96)
      ..lineTo(164, 132)
      ..lineTo(0, 132)
      ..close();
    c.drawPath(
        clouds,
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFF6CEE1), Color(0xFFF7DCE6)])
              .createShader(const Rect.fromLTWH(0, 94, 164, 40)));
    final wolf = Path()
      ..moveTo(53, 116)
      ..lineTo(57, 114)
      ..cubicTo(59, 109, 58, 102, 58, 96)
      ..cubicTo(53, 89, 51, 81, 52, 74)
      ..lineTo(54, 61)
      ..lineTo(53, 57)
      ..cubicTo(52, 54, 49, 52, 50, 51)
      ..quadraticBezierTo(51, 50, 53, 52)
      ..cubicTo(51, 47, 53, 44, 55, 47)
      ..lineTo(57, 50)
      ..quadraticBezierTo(65, 53, 67, 59)
      ..lineTo(71, 63)
      ..quadraticBezierTo(73, 66, 68, 65)
      ..lineTo(72, 69)
      ..lineTo(69, 70)
      ..cubicTo(75, 81, 81, 82, 95, 88)
      ..cubicTo(110, 94, 105, 107, 116, 114)
      ..cubicTo(123, 119, 112, 123, 104, 113)
      ..lineTo(101, 109)
      ..cubicTo(101, 114, 105, 118, 104, 125)
      ..lineTo(100, 125)
      ..lineTo(99, 119)
      ..lineTo(94, 113)
      ..lineTo(90, 110)
      ..lineTo(93, 119)
      ..lineTo(90, 123)
      ..lineTo(85, 122)
      ..lineTo(88, 118)
      ..lineTo(84, 111)
      ..lineTo(82, 104)
      ..lineTo(71, 103)
      ..lineTo(68, 116)
      ..lineTo(67, 119)
      ..lineTo(62, 118)
      ..lineTo(64, 114)
      ..lineTo(65, 101)
      ..lineTo(63, 99)
      ..lineTo(61, 112)
      ..lineTo(59, 117)
      ..close();
    c.drawPath(wolf, _fill(0xFFAC7B9E));
    c.drawPath(
        Path()
          ..moveTo(0, 148)
          ..cubicTo(26, 130, 43, 114, 63, 117)
          ..cubicTo(83, 118, 95, 127, 114, 125)
          ..cubicTo(131, 122, 146, 135, 155, 144)
          ..lineTo(164, 149)
          ..lineTo(0, 149)
          ..close(),
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFB484A3), Color(0xFFB682A0)])
              .createShader(const Rect.fromLTWH(0, 116, 164, 33)));
    c.restore();
  }

  void _resume(Canvas c) {
    c.drawRect(const Rect.fromLTWH(0, 0, 64, 56), _fill(0xFFFDECF2));
    _card(c, const Offset(24, 27), const Size(29, 39), -.27, false);
    _card(c, const Offset(48, 28), const Size(28, 41), .13, true);
  }

  void _confetti(Canvas c) {
    c.drawRect(const Rect.fromLTWH(0, 0, 70, 68), _fill(0xFFFEFEFE));
    final cone = Path()
      ..moveTo(5, 57)
      ..lineTo(19, 27)
      ..quadraticBezierTo(30, 25, 38, 44)
      ..lineTo(8, 59)
      ..quadraticBezierTo(4, 61, 5, 57)
      ..close();
    c.drawPath(
        cone,
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFAB6D1), Color(0xFFEB6FA5)])
              .createShader(const Rect.fromLTWH(5, 27, 33, 33)));
    c.save();
    c.clipPath(cone);
    c.drawPath(
        Path()
          ..moveTo(8, 37)
          ..lineTo(21, 59)
          ..moveTo(18, 23)
          ..lineTo(33, 50),
        _line(0xFFFCE0E8, 5));
    c.restore();
    c.drawOval(const Rect.fromLTWH(18, 25, 21, 10), _fill(0xFFF4A6BE));
    final ribbon = Path()
      ..moveTo(28, 32)
      ..cubicTo(38, 26, 23, 16, 34, 13)
      ..cubicTo(45, 11, 31, 0, 31, 9)
      ..cubicTo(29, 17, 42, 23, 37, 32)
      ..cubicTo(48, 38, 46, 23, 43, 27)
      ..quadraticBezierTo(47, 29, 49, 24);
    c.drawPath(ribbon, _line(0xFFF4CD76, 2.2));
    for (final (x, y, angle, color) in <(double, double, double, int)>[
      (17, 12, -.6, 0xFFD66CA2),
      (7, 25, .6, 0xFFF0CF71),
      (49, 17, .5, 0xFFF0C665),
      (59, 31, .8, 0xFFD9629F),
      (48, 43, .4, 0xFFE57C9F)
    ]) {
      c.save();
      c.translate(x, y);
      c.rotate(angle * math.pi);
      c.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(-2, -2, 4, 5), const Radius.circular(1)),
          _fill(color));
      c.restore();
    }
  }

  @override
  bool shouldRepaint(covariant PartyDecorationPainter oldDelegate) =>
      oldDelegate.kind != kind;
}
