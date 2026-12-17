/// Logo do Zupt: o Z é um tubo por onde as bolinhas correm.
library;

import 'package:flutter/material.dart';

import 'ui.dart';

class ZuptLogo extends StatefulWidget {
  const ZuptLogo({super.key, this.width = 330});
  final double width;

  @override
  State<ZuptLogo> createState() => _ZuptLogoState();
}

class _ZuptLogoState extends State<ZuptLogo> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 6));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Motion.off(context) ? _c.stop() : _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Zupt',
    child: CustomPaint(size: Size(widget.width, widget.width * 260 / 600), painter: _LogoPainter(_c)),
  );
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.t) : super(repaint: t);
  final Animation<double> t;

  static final _z = Path()
    ..moveTo(46, 56)
    ..cubicTo(88, 50, 132, 60, 180, 54)
    ..cubicTo(214, 50, 222, 74, 196, 92)
    ..lineTo(76, 170)
    ..cubicTo(40, 194, 46, 214, 90, 208)
    ..cubicTo(134, 202, 170, 214, 212, 206);

  static final _upt = [
    Path()
      ..moveTo(292, 112)
      ..lineTo(292, 164)
      ..quadraticBezierTo(292, 196, 323, 196)
      ..quadraticBezierTo(354, 196, 354, 164)
      ..lineTo(354, 112),
    Path()
      ..moveTo(398, 112)
      ..lineTo(398, 232)
      ..moveTo(398, 140)
      ..cubicTo(404, 106, 466, 104, 466, 154)
      ..cubicTo(466, 204, 404, 198, 398, 172),
    Path()
      ..moveTo(520, 74)
      ..lineTo(520, 168)
      ..quadraticBezierTo(522, 204, 556, 192)
      ..moveTo(500, 118)
      ..lineTo(552, 118),
  ];

  static Paint _stroke(double width, Color color) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 600);
    const shadow = Offset(5, 10);
    canvas
      ..drawPath(_z.shift(shadow), _stroke(66, ink))
      ..drawPath(_z, _stroke(66, ink))
      ..drawPath(_z, _stroke(52, Colors.white))
      ..drawPath(_z, _stroke(37, const Color(0xFFCDB6FF)));
    for (final p in _upt) {
      canvas.drawPath(p.shift(shadow), _stroke(52, ink));
    }
    for (final p in _upt) {
      canvas.drawPath(p, _stroke(50, ink));
    }
    for (final p in _upt) {
      canvas.drawPath(p, _stroke(30, Colors.white));
    }

    final metric = _z.computeMetrics().first;
    const count = 13;
    for (var i = 0; i < count; i++) {
      final f = (i / count + t.value) % 1;
      // some nas pontas para o laço não "pular"
      final fade = (f < .06 ? f / .06 : (f > .94 ? (1 - f) / .06 : 1.0)).clamp(0.0, 1.0).toDouble();
      final p = metric.getTangentForOffset(f * metric.length)!.position;
      canvas
        ..drawCircle(p, 15, Paint()..color = ink.withValues(alpha: fade))
        ..drawCircle(p, 11, Paint()..color = ballColors[i % 3].withValues(alpha: fade))
        ..drawCircle(p + const Offset(-4, -5), 3.5, Paint()..color = Colors.white.withValues(alpha: .85 * fade));
    }
  }

  @override
  bool shouldRepaint(_LogoPainter old) => false;
}
