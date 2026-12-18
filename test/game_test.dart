import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:zupt/game/logic/game.dart';
import 'package:zupt/game/logic/level.dart';
import 'package:zupt/game/logic/tracks.dart';

Level level([
  List<int> balls = const [2, 0, 1],
  double speed = 14,
  Map<int, int> ice = const {},
  Set<int> hidden = const {},
  Set<int> chameleon = const {},
  int timeLimit = 0,
]) => Level(
  id: 1,
  colors: 3,
  balls: balls,
  speed: speed,
  ice: ice,
  hidden: hidden,
  chameleon: chameleon,
  timeLimit: timeLimit,
  path: const [0, 0, 0, 200, 0, 400, 0, 600],
  star3: 14,
  star2: 22,
);

Game started(Level l) => Game(l, random: Random(1))..started = true;

void run(Game g, double seconds) {
  for (var t = 0.0; t < seconds; t += .03) {
    g.step(.03);
  }
}

/// Jogador ideal: um toque a cada [every] segundos, na cor certa de cada bolinha.
void play(Game g, {double every = .35}) {
  var wait = 0.0;
  for (var i = 0; i < 20000 && !g.over; i++) {
    wait -= .03;
    if (wait <= 0) {
      var covered = g.shots.length;
      for (var k = 0; k < g.balls.length; k++) {
        final b = g.balls[k];
        // um toque por camada: gelo, a cor de fora e a de dentro
        final layers = [for (var j = 0; j <= b.ice; j++) b.color, ?b.inner];
        if (covered >= layers.length) {
          covered -= layers.length;
          continue;
        }
        // cor escondida ou mutável: só dá para acertar quando é a da frente
        if (k == 0 || (!b.hidden && !b.chameleon && !b.jumper)) {
          g.fire(layers[covered]);
          wait = every;
        }
        break;
      }
    }
    g.step(.03);
  }
}

void main() {
  test('o tiro leva tempo para chegar e o acerto estoura a da frente', () {
    final g = started(level())..fire(2);
    g.step(.03);
    expect(g.balls.length, 3);
    run(g, 1);
    expect((g.balls.length, g.lives, g.score), (2, 3, 100));
  });

  test('cor errada custa vida só quando chega', () {
    final g = started(level())..fire(0);
    g.step(.03);
    expect(g.lives, 3);
    run(g, 1);
    expect((g.lives, g.balls.length), (2, 3));
  });

  test('bolinha que chega à base custa vida; sem vidas perde', () {
    final g = started(level(const [0, 0, 0], 200));
    run(g, 5);
    expect((g.lives, g.lost, g.stars), (0, true, 0));
  });

  test('limpar a fila vence e as estrelas dependem do tempo', () {
    for (final (time, stars) in [(0.0, 3), (15.0, 2), (30.0, 1)]) {
      final g = started(level(const [1]))..fire(1);
      g.time = time;
      run(g, 1);
      expect((g.won, g.stars), (true, stars));
    }
  });

  test('perder vida tira estrela mesmo terminando rápido', () {
    final g = started(level(const [1]))..fire(0);
    run(g, 1);
    g.fire(1);
    run(g, 1);
    expect((g.won, g.stars), (true, 2));
  });

  test('a fila começa no início da trilha e só anda depois do já', () {
    final g = Game(level())..fire(1);
    g.step(1);
    expect(g.shots, isEmpty);
    expect(g.balls.first.d, closeTo(588, .5));
    expect(g.use(Power.bomb), isFalse);
  });

  test('gelo pede um acerto a mais; o coringa atravessa', () {
    final g = started(level(const [1, 1], 14, const {0: 1, 1: 2}))..fire(1);
    run(g, 1);
    expect((g.balls.length, g.balls.first.ice), (2, 0));
    g.fire(1);
    run(g, 1);
    expect(g.balls.length, 1);
    g
      ..use(Power.joker)
      ..fire(0);
    run(g, 1);
    expect(g.won, isTrue);
  });

  test('cor escondida aparece quando vira a da frente; camaleão para de trocar na frente', () {
    final g = started(level(const [0, 1, 2], 14, const {}, const {1}, const {2}));
    expect(g.balls[1].hidden, isTrue);
    run(g, 2.5);
    expect((g.balls[0].color, g.balls[2].color), (0, 0));
    g.fire(0);
    run(g, 1);
    expect(g.balls.first.hidden, isFalse);
  });

  test('duas cores pede a de fora e depois a de dentro', () {
    final g = started(level(const [0]));
    g.balls.first.inner = 2;
    g.fire(0);
    run(g, 1);
    expect((g.balls.length, g.balls.first.color, g.lives), (1, 2, 3));
    g.fire(2);
    run(g, 1);
    expect(g.won, isTrue);
  });

  test('saltadora troca com a vizinha, mas não com tiro a caminho', () {
    Game make() => started(
      Level(id: 1, colors: 3, balls: const [0, 1], jumper: const {1}, speed: 5, path: level().path, star3: 9, star2: 9),
    );
    final g = make();
    run(g, hopEvery + .1);
    expect(g.balls.map((b) => b.color), [1, 0]);
    final h = make();
    run(h, hopEvery - .1);
    h.fire(0);
    run(h, .3);
    expect(h.balls.first.color, 0);
  });

  test('botões embaralham a cada poucas bolinhas estouradas', () {
    final g = started(
      Level(
        id: 1,
        colors: 3,
        balls: List.filled(8, 0),
        shuffle: true,
        speed: 5,
        path: level().path,
        star3: 9,
        star2: 9,
      ),
    );
    for (var i = 0; i < shuffleEvery; i++) {
      g.fire(0);
      run(g, 1.5);
    }
    expect(g.order.take(3), isNot([0, 1, 2]));
    expect(g.order.toSet(), {0, 1, 2, 3});
  });

  test('tempo esgotado perde a fase', () {
    final g = started(level(const [0], 14, const {}, const {}, const {}, 2));
    run(g, 3);
    expect((g.lost, g.timedOut, g.won), (true, true, false));
  });

  test('segunda chance devolve uma vida e tempo', () {
    final g = started(level(const [0, 0], 14, const {}, const {}, const {}, 2));
    run(g, 3);
    g.revive();
    expect((g.lost, g.lives, g.timedOut, g.balls.length), (false, 1, false, 2));
    run(g, 30);
    expect(g.lost, isTrue);
  });

  test('poderes: a bomba voa e estoura três; vida, lento e coringa', () {
    final g = started(level(const [0, 0, 0, 0]))..use(Power.bomb);
    expect(g.balls.length, 4);
    run(g, 1.5);
    expect(g.balls.length, 1);
    g.use(Power.life);
    expect(g.lives, 4);
    g.use(Power.slow);
    expect(g.slowLeft, 8);
  });

  test('arcade não acaba, ganha cores e acelera até perder', () {
    final g = started(Level.arcade());
    play(g, every: .5);
    expect(g.lost, isTrue);
    expect(g.won, isFalse);
    expect(g.popped, greaterThan(60));
    expect(g.colors, 4);
  });

  test('um bom jogador ganha as 500 fases com 2 estrelas ou mais', () {
    var timed = 0;
    for (var id = 1; id <= levelCount; id++) {
      final l = Level.of(id, random: Random(id));
      expect(l.balls.every((c) => c >= 0 && c < l.colors), isTrue, reason: 'fase $id');
      if (l.timeLimit > 0) {
        timed++;
        expect(l.timeLimit, greaterThan(l.star2), reason: 'fase $id');
      }
      final g = started(l);
      play(g);
      expect(g.won, isTrue, reason: 'fase $id: ${g.time.round()}s, ${g.balls.length} restantes, vidas ${g.lives}');
      expect(g.stars, greaterThanOrEqualTo(2), reason: 'fase $id: ${g.time.round()}s de ${l.star2}s');
    }
    expect(timed, inInclusiveRange(40, 60));
  });

  test('as trilhas variam: nunca a mesma duas vezes seguidas e as difíceis são as mais longas', () {
    final used = <List<double>>{};
    for (var id = 1; id <= levelCount; id++) {
      final l = Level.of(id, random: Random(1));
      used.add(l.path);
      if (id > 1) expect(l.path, isNot(same(Level.of(id - 1, random: Random(1)).path)), reason: 'fase $id');
    }
    expect(used.length, tracks.length);
    final easy = [
      for (var i = 11; i <= 500; i++)
        if ((i - 1) % 10 < 4) Level.of(i, random: Random(1)).length,
    ];
    final hard = [
      for (var i = 11; i <= 500; i++)
        if ((i - 1) % 10 > 6) Level.of(i, random: Random(1)).length,
    ];
    expect(hard.reduce((a, b) => a + b) / hard.length, greaterThan(easy.reduce((a, b) => a + b) / easy.length));
  });

  test('cada bloco sobe em ondas de 10 fases e a base cresce de um bloco para o outro', () {
    final byBlock = <double>[];
    for (var b = 0; b < 10; b++) {
      final f = [for (var i = 0; i < 50; i++) Level.of(b * 50 + i + 1, random: Random(1))];
      for (var w = 0; w < 5; w++) {
        final wave = f.sublist(w * 10, w * 10 + 10);
        expect(wave[0].speed, lessThan(wave[5].speed), reason: 'bloco $b onda $w: fácil < média');
        expect(wave[5].speed, lessThan(wave[9].speed), reason: 'bloco $b onda $w: média < difícil');
        expect(wave[0].balls.length, lessThan(wave[9].balls.length));
      }
      byBlock.add(f.map((l) => l.speed).reduce((a, c) => a + c) / 50);
    }
    for (var b = 1; b < 10; b++) {
      expect(byBlock[b], greaterThan(byBlock[b - 1]), reason: 'bloco $b');
    }
  });

  test('fáceis treinam só a novidade; as difíceis juntam as mecânicas anteriores', () {
    Set<Mechanic> at(int id) => Level.of(id, random: Random(3)).mechanics..removeAll([Mechanic.timed, Mechanic.color4]);
    for (final b in [2, 4, 5, 7]) {
      final fresh = unlocks[b]!;
      expect(at(b * 50 + 2), {fresh}, reason: 'bloco $b, fácil');
      for (final k in [7, 8, 9, 17, 29, 39]) {
        final m = at(b * 50 + k + 1);
        expect(
          m,
          containsAll(
            unlocks.take(b + 1).whereType<Mechanic>().where((x) => x != Mechanic.shuffle && x != Mechanic.color4),
          ),
        );
      }
    }
  });

  test('cada bloco estreia uma mecânica e mantém as anteriores', () {
    Set<Mechanic> at(int id) => Level.of(id, random: Random(0)).mechanics..remove(Mechanic.timed);
    expect(at(50), isEmpty);
    expect(at(51), {Mechanic.ice});
    expect(at(101), {Mechanic.hidden});
    expect(at(120), {Mechanic.ice, Mechanic.hidden});
    expect(at(151), {Mechanic.color4});
    expect(at(220), containsAll([Mechanic.color4, Mechanic.chameleon, Mechanic.ice, Mechanic.hidden]));
    expect(at(301), {Mechanic.color4, Mechanic.duo});
    expect(at(351), {Mechanic.color4, Mechanic.blink});
    expect(at(401), {Mechanic.color4, Mechanic.shuffle});
    expect(at(451), {Mechanic.color4, Mechanic.jumper});
    expect(at(480), containsAll(Mechanic.values.toSet()..removeAll([Mechanic.timed, Mechanic.shuffle])));
  });

  test('as cores mudam a cada tentativa, em quantidades equilibradas', () {
    final a = Level.of(200, random: Random(1)), b = Level.of(200, random: Random(2));
    expect(a.balls, isNot(b.balls));
    expect(a.speed, b.speed);
    expect(a.ice.keys, b.ice.keys);
    final counts = [for (var c = 0; c < a.colors; c++) a.balls.where((x) => x == c).length];
    expect(counts.reduce(max) - counts.reduce(min), lessThanOrEqualTo(3));
  });
}
