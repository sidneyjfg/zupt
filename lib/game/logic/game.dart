/// Regras do jogo em Dart puro. Distâncias são medidas ao longo da trilha, a partir da base.
library;

import 'dart:math';

import 'level.dart';

const double gap = 41,
    shotSpeed = 560,
    bombSpeed = 420,
    hitReach = 36,
    windup = 70,
    chameleonEvery = 2.2,
    hopEvery = 2.6;
const int shuffleEvery = 6;
const int maxLives = 3, joker = -1, bombShot = -2;

class Ball {
  Ball(
    this.color,
    this.d, {
    this.ice = 0,
    this.hidden = false,
    this.chameleon = false,
    this.inner,
    this.blink = false,
    this.jumper = false,
  });
  int color, ice;

  /// Cor escondida até a bolinha virar a da frente.
  bool hidden;

  /// Troca de cor enquanto não é a da frente.
  final bool chameleon;

  /// Cor de dentro, que aparece depois do primeiro acerto.
  int? inner;

  /// Apaga a cor de tempos em tempos (só no desenho).
  final bool blink;

  /// Troca de lugar com a vizinha; [hop] alterna o lado e [slide] suaviza o pulo.
  final bool jumper;
  int hop = 1;
  double d, slide = 0;
}

/// d negativo = o lançador ainda está inflando.
class Shot {
  Shot(this.color) : d = -windup;
  final int color;
  double d;
}

enum Kind { fire, hit, crack, ice, miss, leak, boom, power, won, lost }

class Event {
  Event(this.kind, {this.d = 0, this.color = 0, this.points = 0});
  final Kind kind;
  final double d;

  /// Em [Kind.power], é o índice do poder.
  final int color, points;
}

enum Power { bomb, slow, joker, life }

class Game {
  /// A fila entra pelo começo da trilha (o topo), do outro lado do lançador.
  Game(this.level, {Random? random}) : _length = level.length, _random = random ?? Random() {
    for (var i = 0; i < level.balls.length; i++) {
      balls.add(
        Ball(
          level.balls[i],
          _length - 12 + i * gap,
          ice: level.ice[i] ?? 0,
          hidden: level.hidden.contains(i),
          chameleon: level.chameleon.contains(i),
          inner: level.duo[i],
          blink: level.blink.contains(i),
          jumper: level.jumper.contains(i),
        ),
      );
    }
    _refill();
  }

  final Level level;
  final double _length;
  final Random _random;
  final List<Ball> balls = [];
  final List<Shot> shots = [];
  final List<Event> _events = [];
  int lives = maxLives, score = 0, streak = 0, bestStreak = 0, popped = 0, damage = 0;
  double time = 0, slowLeft = 0, _paint = 0, _hopWait = 0;

  /// Cores dos botões, da esquerda para a direita; vira outra lista a cada embaralhada.
  late List<int> order = [for (var i = 0; i < 4; i++) i];
  bool started = false, jokerArmed = false, timedOut = false, _ended = false;

  /// Congela a fase (tutorial guiado): nada anda até soltar.
  bool freeze = false;

  bool get won => !level.endless && balls.isEmpty && lives > 0 && !timedOut;
  bool get lost => lives <= 0 || timedOut;
  bool get over => won || lost;

  /// Segundos que restam, ou null nas fases sem limite.
  double? get timeLeft => level.timeLimit == 0 ? null : max(0, level.timeLimit - time);

  /// Quantas cores estão em jogo agora (o arcade ganha a quarta aos 45 s).
  int get colors => level.endless && time > 45 ? 4 : level.colors;

  /// Pelo tempo, mas cada vida perdida tira uma estrela possível.
  int get stars {
    if (!won) return 0;
    final byTime = time <= level.star3 ? 3 : (time <= level.star2 ? 2 : 1);
    return min(byTime, max(1, maxLives - damage));
  }

  /// Eventos desde a última leitura (para animação e som).
  List<Event> drain() {
    final out = List<Event>.of(_events);
    _events.clear();
    return out;
  }

  void fire(int color) {
    if (over || !started) return;
    shots.add(Shot(jokerArmed ? joker : color));
    jokerArmed = false;
    _events.add(Event(Kind.fire, color: color));
  }

  /// Devolve false se o poder não pôde ser usado agora (aí não se gasta).
  bool use(Power p) {
    if (over || !started || (p == Power.joker && jokerArmed)) return false;
    switch (p) {
      case Power.bomb:
        shots.add(Shot(bombShot));
      case Power.slow:
        slowLeft = 8;
      case Power.joker:
        jokerArmed = true;
      case Power.life:
        lives++;
    }
    _events.add(Event(Kind.power, color: p.index));
    return true;
  }

  void step(double dt) {
    if (!started || over || freeze) return;
    time += dt;
    if (timeLeft == 0) {
      timedOut = true;
      return _checkEnd();
    }
    _move(dt);
    for (final s in List<Shot>.of(shots)) {
      s.d += (s.color == bombShot ? bombSpeed : shotSpeed) * dt;
      if (balls.isEmpty || lives <= 0) break;
      final front = balls.first;
      if (s.d < 0 || s.d < front.d - hitReach) continue;
      shots.remove(s);
      if (s.color == bombShot) {
        _explode(front.d);
      } else {
        _hit(s, front);
      }
    }
    while (lives > 0 && balls.isNotEmpty && balls.first.d <= 0) {
      final b = balls.removeAt(0);
      lives--;
      damage++;
      streak = 0;
      _events.add(Event(Kind.leak, color: b.color));
    }
    _refill();
    if (balls.isNotEmpty) balls.first.hidden = false;
    _checkEnd();
  }

  /// Velocidade atual das bolinhas (px/s), para depuração.
  double pace = 0;

  void _move(double dt) {
    // entra correndo e vai freando até o meio da trilha
    final rush = balls.isEmpty ? 0.0 : max(0.0, balls.first.d - _length * .5) * 1.2;
    final base = level.endless ? min(120.0, level.speed + time * .25) : level.speed;
    final speed = pace = (base + rush) * (slowLeft > 0 ? .4 : 1);
    if (slowLeft > 0) slowLeft -= dt;
    for (final b in balls) {
      b.d -= speed * dt;
    }
    for (final b in balls) {
      b.slide *= exp(-dt * 9);
    }
    _hopWait += dt;
    // nunca com um tiro a caminho: o jogador não perde vida por um pulo depois do toque
    if (_hopWait >= hopEvery && shots.isEmpty) {
      _hopWait = 0;
      _hop();
    }
    _paint += dt;
    if (_paint < chameleonEvery) return;
    _paint = 0;
    for (final b in balls.skip(1)) {
      if (b.chameleon) b.color = (b.color + 1) % colors;
    }
  }

  void _hop() {
    final moved = <Ball>{};
    for (final b in [...balls.where((b) => b.jumper)]) {
      final i = balls.indexOf(b);
      var j = i + b.hop;
      if (j < 0 || j >= balls.length) j = i - b.hop;
      if (j < 0 || j >= balls.length || moved.contains(b) || moved.contains(balls[j])) continue;
      final other = balls[j];
      final d = b.d;
      b
        ..slide = d - other.d
        ..d = other.d
        ..hop = -b.hop;
      other
        ..slide = other.d - d
        ..d = d;
      balls[i] = other;
      balls[j] = b;
      moved.addAll([b, other]);
    }
  }

  void _hit(Shot s, Ball front) {
    if (s.color != joker && s.color != front.color) {
      lives--;
      damage++;
      streak = 0;
      _events.add(Event(Kind.miss, d: front.d, color: s.color));
      return;
    }
    streak++;
    bestStreak = max(bestStreak, streak);
    // gelo: cada acerto tira uma camada; o coringa atravessa
    if (front.ice > 0 && s.color != joker) {
      front.ice--;
      score += 50;
      _events.add(Event(Kind.ice, d: front.d, color: front.color, points: 50));
      return;
    }
    if (front.inner != null && s.color != joker) {
      front.color = front.inner!;
      front.inner = null;
      score += 50;
      _events.add(Event(Kind.crack, d: front.d, color: s.color, points: 50));
      return;
    }
    _pop(100 * (1 + streak ~/ 5));
  }

  void _pop(int points) {
    final b = balls.removeAt(0);
    popped++;
    score += points;
    if (level.shuffle && popped % shuffleEvery == 0) _shuffle();
    _events.add(Event(Kind.hit, d: b.d, color: b.color, points: points));
  }

  void _shuffle() {
    final next = order.sublist(0, colors);
    final before = next.join();
    while (next.join() == before) {
      next.shuffle(_random);
    }
    order = [...next, for (var i = colors; i < 4; i++) i];
  }

  void _explode(double d) {
    _events.add(Event(Kind.boom, d: d));
    for (var i = 0; i < 3 && balls.isNotEmpty; i++) {
      _pop(100);
    }
  }

  void _refill() {
    if (!level.endless) return;
    while (balls.length < 12 || balls.last.d < _length + 200) {
      final ice = time > 90 && _random.nextDouble() < .1 ? 1 : 0;
      final hidden = ice == 0 && balls.isNotEmpty && time > 150 && _random.nextDouble() < .12;
      final d = balls.isEmpty ? _length - 12 : max(balls.last.d + gap, _length - 12);
      balls.add(Ball(_random.nextInt(colors), d, ice: ice, hidden: hidden));
    }
  }

  /// Segunda chance (anúncio premiado): uma vida, fila recuada e, com limite, mais 20 s.
  void revive() {
    if (!lost) return;
    lives = 1;
    if (timedOut) time = max(0, level.timeLimit - 20);
    timedOut = false;
    _ended = false;
    final back = balls.isEmpty ? 0.0 : max(0.0, _length * .7 - balls.first.d);
    for (final b in balls) {
      b.d += back;
    }
  }

  void _checkEnd() {
    if (_ended || !over) return;
    _ended = true;
    shots.clear();
    if (won) score += ((level.star2 - time) * 50).clamp(0, double.infinity).round();
    _events.add(Event(won ? Kind.won : Kind.lost));
  }
}
