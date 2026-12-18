/// Desenho do jogo (Flame): trilha, bolinhas, lançador, poderes e estouros, em coordenadas 390x844.
library;

import 'dart:math';
import 'dart:ui' as ui;

import 'package:flame/game.dart' show FlameGame;
import 'package:flutter/material.dart';

import '../../app/ui.dart';
import '../logic/game.dart';

class _Burst {
  _Burst(this.at, this.color, this.text, {this.big = false});
  final Offset at;
  final Color color;
  final TextPainter? text;
  final bool big;
  double age = 0;
  double get life => big ? .7 : .45;
}

class ZuptGame extends FlameGame {
  ZuptGame(this.logic, {required this.onEvent, required this.onTick, required this.colorblind, required this.calm});

  /// Lançadores de cada mundo: os luminosos (neon, cristal) ficam nos cenários de noite e espaço.
  static const _launchers = [
    [0, 1, 5], // campo
    [3, 1, 0], // lagoa
    [2, 4], // vale
    [0, 1], // deserto
    [3, 4], // neve
    [5, 0], // doces
    [2], // espaço
    [4, 1], // caverna
    [5, 3], // céu
    [1, 2], // vulcão
  ];

  final Game logic;
  final void Function(Event) onEvent;
  final VoidCallback onTick;
  bool colorblind;
  final bool calm;

  /// Segundos de 3, 2, 1, Já; zerado, a fila entra. Com [hold] a contagem espera o tutorial.
  double countdown = 3;
  bool hold = false;

  late final ui.Path _track = _buildTrack();
  late final ui.PathMetric _metric = _track.computeMetrics().first;
  late final ui.Image _launcher, _bomb, _heart, _clockIcon;
  final List<_Burst> _bursts = [];
  double _spit = 1, _clock = 0, _shake = 0, _slow = 0;
  double _heartFly = 1, _clockPop = 1;

  @override
  Color backgroundColor() => const Color(0x00000000);

  @override
  Future<void> onLoad() async {
    images.prefix = 'assets/images/';
    final set = _launchers[logic.level.world - 1];
    _launcher = await images.load('icons/launcher${set[logic.level.id % set.length]}.png');
    _bomb = await images.load('icons/bomb.png');
    _heart = await images.load('icons/heart.png');
    _clockIcon = await images.load('icons/clock.png');
  }

  ui.Path _buildTrack() {
    final n = logic.level.path;
    final path = ui.Path()..moveTo(n[0], n[1]);
    for (var i = 2; i + 5 < n.length; i += 6) {
      path.cubicTo(n[i], n[i + 1], n[i + 2], n[i + 3], n[i + 4], n[i + 5]);
    }
    return path;
  }

  /// Posição a d px da base; além do fim, continua para cima (fora da tela).
  Offset _at(double d) {
    final end = _metric.length;
    if (d >= end) return _metric.getTangentForOffset(end)!.position.translate(0, end - d);
    return _metric.getTangentForOffset(max(0, d))!.position;
  }

  TextPainter _label(String text) => TextPainter(
    text: TextSpan(
      text: text,
      style: white(26).copyWith(fontFamily: 'Fredoka', letterSpacing: 1),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  void update(double dt) {
    super.update(dt);
    final step = min(dt, .05); // um travamento não teleporta a fila
    if (countdown > -1 && !hold) {
      countdown -= step;
      if (countdown <= 0) logic.started = true;
    }
    logic.step(step);
    _clock += step;
    _spit = min(1, _spit + step / .34);
    _shake = max(0, _shake - step);
    _slow = (_slow + (logic.slowLeft > 0 ? step : -step) * 3).clamp(0, 1);
    _heartFly = min(1, _heartFly + step / .9);
    _clockPop = min(1, _clockPop + step / .8);
    for (final e in logic.drain()) {
      _react(e);
      onEvent(e);
    }
    for (final b in _bursts) {
      b.age += step;
    }
    _bursts.removeWhere((b) => b.age > b.life);
    onTick();
  }

  void _react(Event e) {
    final color = ballColors[e.color.clamp(0, 3)];
    switch (e.kind) {
      case Kind.fire:
        _spit = 0;
      case Kind.hit:
        _bursts.add(_Burst(_at(e.d), color, _label('+${e.points}')));
      case Kind.crack || Kind.ice:
        _bursts.add(_Burst(_at(e.d), const Color(0xFFBFEFFF), _label('mais um!')));
      case Kind.miss || Kind.leak:
        _bursts.add(_Burst(_at(e.d), color, _label('−1')));
      case Kind.boom:
        _bursts.add(_Burst(_at(e.d), const Color(0xFFFF9D14), null, big: true));
        if (!calm) _shake = .35;
      case Kind.power:
        switch (Power.values[e.color]) {
          case Power.bomb:
            _spit = 0;
          case Power.slow:
            _clockPop = 0;
          case Power.life:
            _heartFly = 0;
          case Power.joker:
            break;
        }
      case Kind.won || Kind.lost:
        break;
    }
  }

  // inflar e cuspir: (instante, largura, altura)
  static const _frames = [(0.0, 1.0, 1.0), (.3, 1.3, 1.16), (.55, .84, 1.2), (.75, 1.08, .92), (1.0, 1.0, 1.0)];

  (double, double) _squash() {
    if (calm) return (1, 1);
    for (var i = 1; i < _frames.length; i++) {
      final (t1, x1, y1) = _frames[i];
      if (_spit <= t1) {
        final (t0, x0, y0) = _frames[i - 1];
        final k = Curves.easeInOut.transform((_spit - t0) / (t1 - t0));
        return (x0 + (x1 - x0) * k, y0 + (y1 - y0) * k);
      }
    }
    return (1, 1);
  }

  Paint _stroke(double w, Color c) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..color = c;

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final scale = min(size.x / 390, size.y / 844);
    final top = _at(_metric.length);
    final road = ui.Path.from(_track)
      ..moveTo(top.dx, top.dy)
      ..lineTo(top.dx, top.dy - 400);
    final shake = Offset(sin(_clock * 90), cos(_clock * 70)) * (_shake * 16);
    if (_slow > 0) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, size.x, size.y),
        Paint()..color = const Color(0xFF1479E8).withValues(alpha: .25 * _slow),
      );
    }
    canvas
      ..save()
      ..translate((size.x - 390 * scale) / 2, size.y - 844 * scale)
      ..scale(scale)
      ..translate(shake.dx, shake.dy)
      ..drawPath(road.shift(const Offset(0, 7)), _stroke(56, const Color(0x47140832)))
      ..drawPath(road, _stroke(54, Colors.white))
      ..drawPath(road, _stroke(45, const Color(0xFFB45CFF)))
      ..drawPath(road, _stroke(39, const Color(0xFFE7D6FF)));

    _renderLauncher(canvas);
    for (final b in logic.balls) {
      paintBall(canvas, _at(b.d + b.slide), b, _clock, colorblind);
    }
    for (final s in logic.shots) {
      if (s.d < 0) continue;
      if (s.color == bombShot) {
        _renderBomb(canvas, s.d);
        continue;
      }
      final color = s.color == joker ? (_clock * 12).floor() % 3 : s.color;
      for (var k = 4; k >= 1; k--) {
        final d = s.d - k * 15;
        if (d > 0) {
          canvas.drawCircle(_at(d), 13 - k * 2, Paint()..color = ballColors[color].withValues(alpha: .55 - k * .1));
        }
      }
      paintDisc(canvas, _at(s.d), min(18.0, 9 + s.d * .2), color, Colors.white, colorblind);
    }
    for (final b in _bursts) {
      _renderBurst(canvas, b);
    }
    _renderPowers(canvas);
    canvas.restore();
  }

  void _renderLauncher(Canvas canvas) {
    const side = 140.0;
    final mouth = _at(0);
    final (sx, sy) = _squash();
    // a boca fica a 18,6% do topo da imagem; a base é o ponto fixo do inflar
    final bottom = mouth.dy + side * .8;
    canvas
      ..save()
      ..translate(mouth.dx, bottom)
      ..scale(sx, sy)
      ..translate(-side / 2, -side * .986);
    _image(canvas, _launcher, const Rect.fromLTWH(0, 0, side, side));
    canvas.restore();
  }

  void _image(Canvas canvas, ui.Image image, Rect to, [double opacity = 1]) => canvas.drawImageRect(
    image,
    Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
    to,
    Paint()
      ..filterQuality = FilterQuality.medium
      ..color = Color.fromRGBO(255, 255, 255, opacity),
  );

  void _renderBomb(Canvas canvas, double d) {
    final p = _at(d);
    canvas
      ..save()
      ..translate(p.dx, p.dy)
      ..rotate(sin(_clock * 14) * .25);
    _image(canvas, _bomb, const Rect.fromLTWH(-30, -34, 60, 60));
    canvas.restore();
    // pavio pegando fogo
    final tip = p + const Offset(16, -28);
    final flick = 1 + sin(_clock * 40) * .25;
    canvas
      ..drawCircle(tip, 11 * flick, Paint()..color = const Color(0x88FF6A00))
      ..drawCircle(tip, 7 * flick, Paint()..color = const Color(0xFFFF9D14))
      ..drawCircle(tip, 3.5 * flick, Paint()..color = const Color(0xFFFFF3B0));
    for (var i = 0; i < 5; i++) {
      final k = (_clock * 3 + i / 5) % 1;
      final a = i * 1.3 + _clock * 5;
      canvas.drawCircle(
        tip + Offset(cos(a) * 18 * k, sin(a) * 18 * k - 8 * k),
        3 * (1 - k),
        Paint()..color = const Color(0xFFFFD11A).withValues(alpha: 1 - k),
      );
    }
  }

  void _renderPowers(Canvas canvas) {
    final mouth = _at(0);
    if (logic.jokerArmed) {
      // anel arco-íris na boca do lançador
      final ring = Rect.fromCircle(center: mouth, radius: 30 + sin(_clock * 6) * 3);
      for (var i = 0; i < 4; i++) {
        canvas.drawArc(ring, _clock * 4 + i * pi / 2, 1.2, false, _stroke(7, ballColors[i]));
      }
    }
    if (_clockPop < 1) {
      final k = Curves.easeOutBack.transform(min(1, _clockPop * 2.5));
      final r = 70 * k;
      _image(
        canvas,
        _clockIcon,
        Rect.fromCircle(center: const Offset(195, 360), radius: r),
        (1 - max(0, _clockPop - .6) / .4).clamp(0, 1).toDouble(),
      );
    }
    if (_heartFly < 1) {
      // sai do botão e sobe em arco até as vidas
      final t = Curves.easeInOut.transform(_heartFly);
      const from = Offset(285, 800), ctrl = Offset(300, 300), to = Offset(55, 30);
      final p = from * ((1 - t) * (1 - t)) + ctrl * (2 * t * (1 - t)) + to * (t * t);
      _image(canvas, _heart, Rect.fromCircle(center: p, radius: 20 + 22 * sin(pi * t)));
    }
  }

  void _renderBurst(Canvas canvas, _Burst b) {
    final k = Curves.easeOutCubic.transform(b.age / b.life);
    if (b.big) {
      canvas
        ..drawCircle(b.at, 20 + 110 * k, Paint()..color = const Color(0xFFFFF3B0).withValues(alpha: .8 * (1 - k)))
        ..drawCircle(b.at, 20 + 130 * k, _stroke(10 * (1 - k) + 1, b.color.withValues(alpha: 1 - k)));
    }
    final paint = Paint()..color = b.color.withValues(alpha: 1 - k);
    final count = b.big ? 24 : 10;
    for (var i = 0; i < count; i++) {
      final a = i * pi * 2 / count;
      final reach = b.big ? 30 + 120 * k * (i.isEven ? 1 : .65) : 14 + 34 * k;
      canvas.drawCircle(b.at + Offset(cos(a), sin(a)) * reach, (b.big ? 11 : 6) * (1 - k) + 1, paint);
    }
    b.text?.paint(canvas, b.at + Offset(-b.text!.width / 2, -36 - 22 * k));
  }
}

void paintDisc(Canvas canvas, Offset p, double r, int color, Color rim, bool colorblind) {
  canvas
    ..drawCircle(p + const Offset(0, 4), r, Paint()..color = const Color(0x40140832))
    ..drawCircle(p, r, Paint()..color = rim)
    ..drawCircle(p, r - 3, Paint()..color = ballColors[color])
    ..drawCircle(p + Offset(-r * .3, -r * .36), r * .2, Paint()..color = Colors.white.withValues(alpha: .9));
  if (colorblind) paintSymbol(canvas, p, r * .34, color);
}

Paint _line(double w) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..color = Colors.white;

/// Uma bolinha da fila, com gelo, cor escondida ou anel de camaleão.
void paintBall(Canvas canvas, Offset p, Ball b, double clock, bool colorblind) {
  if (b.hidden) {
    canvas
      ..drawCircle(p + const Offset(0, 4), 19, Paint()..color = const Color(0x40140832))
      ..drawCircle(p, 19, Paint()..color = ink)
      ..drawCircle(p, 16, Paint()..color = const Color(0xFF8D82B5));
    final q = TextPainter(
      text: TextSpan(
        text: '?',
        style: white(24).copyWith(fontFamily: 'Fredoka'),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    q.paint(canvas, p - Offset(q.width / 2, q.height / 2));
    return;
  }
  if (b.blink && clock % 3 > 2) {
    // apagada: nem cor nem símbolo
    canvas
      ..drawCircle(p + const Offset(0, 4), 19, Paint()..color = const Color(0x40140832))
      ..drawCircle(p, 19, Paint()..color = ink)
      ..drawCircle(p, 16, Paint()..color = const Color(0xFFD9D3EC));
  } else {
    paintDisc(canvas, p, 19, b.color, ink, colorblind);
  }
  if (b.inner != null) paintDisc(canvas, p + const Offset(9, 8), 11, b.inner!, Colors.white, colorblind);
  if (b.jumper) {
    // selo com setas para os dois lados: vai pular
    final badge = p + const Offset(0, 14);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: badge, width: 34, height: 17), const Radius.circular(9)),
      Paint()..color = ink,
    );
    final nudge = sin(clock * 6) * 1.5;
    for (final side in const [-1.0, 1.0]) {
      final x = badge.dx + side * (9 + nudge);
      canvas.drawPath(
        ui.Path()
          ..moveTo(x - side * 3, badge.dy - 4)
          ..lineTo(x + side * 2, badge.dy)
          ..lineTo(x - side * 3, badge.dy + 4),
        _line(2.5),
      );
    }
    canvas.drawLine(badge - Offset(5 + nudge, 0), badge + Offset(5 + nudge, 0), _line(2));
  }
  if (b.chameleon) {
    // arco que gira em volta: a cor ainda vai trocar
    final arc = Rect.fromCircle(center: p, radius: 22);
    for (var i = 0; i < 3; i++) {
      canvas.drawArc(arc, clock * 2.4 + i * pi * 2 / 3, 1.1, false, _line(3));
    }
  }
  if (b.ice > 0) {
    canvas
      ..drawCircle(p, 21, Paint()..color = const Color(0xFFBFEFFF).withValues(alpha: b.ice > 1 ? .72 : .5))
      ..drawCircle(p, 21, _line(b.ice > 1 ? 4 : 2.5))
      ..drawLine(p + const Offset(-14, -8), p + const Offset(-3, -2), _line(1.8))
      ..drawLine(p + const Offset(-3, -2), p + const Offset(-7, 9), _line(1.8))
      ..drawLine(p + const Offset(14, 6), p + const Offset(4, 3), _line(1.8));
  }
}
