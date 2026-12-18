/// As 500 fases saem do número da fase (mesma semente, mesma fase). Mexer no gerador muda todas.
library;

import 'dart:math';

const levelCount = 500, levelsPerWorld = 50;

// trilhas: início (boca do lançador) + segmentos cúbicos
const tracks = <List<double>>[
  [
    195,
    580,
    40,
    535,
    50,
    454,
    190,
    427,
    330,
    400,
    370,
    364,
    300,
    292,
    230,
    220,
    60,
    265,
    90,
    175,
    120,
    85,
    260,
    121,
    230,
    40,
  ],
  [
    195,
    580,
    330,
    540,
    350,
    470,
    220,
    430,
    60,
    385,
    40,
    330,
    150,
    285,
    290,
    230,
    380,
    200,
    290,
    140,
    210,
    90,
    110,
    130,
    120,
    40,
  ],
  [
    195,
    580,
    90,
    560,
    40,
    500,
    110,
    450,
    210,
    385,
    360,
    460,
    345,
    360,
    330,
    270,
    40,
    330,
    55,
    220,
    70,
    100,
    300,
    160,
    195,
    40,
  ],
];

/// Dificuldade secundária: cada bloco de 50 fases libera uma e mantém as anteriores.
enum Mechanic { ice, hidden, color4, chameleon, thickIce, duo, blink, shuffle, jumper, timed }

// o que estreia em cada bloco (o relógio não entra aqui: aparece em qualquer fase)
const unlocks = <Mechanic?>[
  null,
  Mechanic.ice,
  Mechanic.hidden,
  Mechanic.color4,
  Mechanic.chameleon,
  Mechanic.thickIce,
  Mechanic.duo,
  Mechanic.blink,
  Mechanic.shuffle,
  Mechanic.jumper,
];

class Level {
  const Level({
    required this.id,
    required this.colors,
    required this.balls,
    required this.speed,
    required this.path,
    required this.star3,
    required this.star2,
    this.ice = const {},
    this.hidden = const {},
    this.chameleon = const {},
    this.duo = const {},
    this.blink = const {},
    this.jumper = const {},
    this.shuffle = false,
    this.timeLimit = 0,
    this.endless = false,
  });

  /// Fase [id] de 1 a 500. Quantidade, velocidade e mecânicas vêm do número da fase;
  /// as cores são sorteadas a cada tentativa ([random]), em quantidades iguais.
  factory Level.of(int id, {Random? random}) {
    final b = (id - 1) ~/ levelsPerWorld, k = (id - 1) % levelsPerWorld;
    final rules = Random(id * 7919), paint = random ?? Random();
    final open = unlocks.take(b + 1).whereType<Mechanic>().toSet();
    final colors = open.contains(Mechanic.color4) ? 4 : 3;
    // ondas de 10 fases: 4 fáceis, 3 médias, 3 difíceis. A base sobe com o número da fase
    // (10 a 46 bolinhas, 22 a 62 px/s, rápido no começo) e o nível da onda a escala.
    final tier = switch (k % 10) {
      < 4 => 0,
      < 7 => 1,
      _ => 2,
    };
    final n = ((10 + (id - 1) * 36 ~/ (levelCount - 1)) * const [.85, 1.0, 1.15][tier]).round();
    final speed = (22 + 40 * pow((id - 1) / (levelCount - 1), .55).toDouble()) * const [.85, 1.0, 1.2][tier];

    final balls = [for (var i = 0; i < n; i++) i % colors]..shuffle(paint);
    for (var i = 2; i < n; i++) {
      // nunca três iguais seguidas
      if (balls[i] == balls[i - 1] && balls[i] == balls[i - 2]) balls[i] = (balls[i] + 1) % colors;
    }

    final fresh = unlocks[b];
    // nos blocos finais tudo aparece junto, um pouco mais a cada bloco
    double share(Mechanic m) {
      if (!open.contains(m)) return 0;
      if (m == fresh) return k < 3 ? .12 : const [.15, .22, .26][tier];
      // as fáceis só treinam a novidade; as anteriores voltam nas médias e, mais, nas difíceis
      if (tier == 0) return 0;
      if (tier == 1) return .05;
      // nos blocos finais são muitas mecânicas: cada uma pesa um pouco menos
      return b >= 6 ? .07 : .09;
    }

    final ice = <int, int>{}, hidden = <int>{}, chameleon = <int>{}, blink = <int>{}, jumper = <int>{};
    final duo = <int, int>{};
    final free = [for (var i = 1; i < n; i++) i]..shuffle(rules);
    Iterable<int> take(Mechanic m) {
      final want = (n * share(m)).round();
      final count = m == fresh ? max(2, want) : want;
      final picked = free.take(count).toList();
      free.removeRange(0, picked.length);
      return picked;
    }

    // a novidade escolhe primeiro
    for (final m in [?fresh, ...open.where((m) => m != fresh)]) {
      switch (m) {
        case Mechanic.ice:
          for (final i in take(m)) {
            ice[i] = 1;
          }
        case Mechanic.thickIce:
          for (final i in take(m)) {
            ice[i] = 2;
          }
        case Mechanic.hidden:
          hidden.addAll(take(m));
        case Mechanic.chameleon:
          chameleon.addAll(take(m));
        case Mechanic.duo:
          for (final i in take(m)) {
            duo[i] = (balls[i] + 1 + paint.nextInt(colors - 1)) % colors;
          }
        case Mechanic.blink:
          blink.addAll(take(m));
        case Mechanic.jumper:
          jumper.addAll(take(m));
        case Mechanic.color4 || Mechanic.shuffle || Mechanic.timed:
          break;
      }
    }

    final shots = n + ice.values.fold(0, (a, v) => a + v) + duo.length;
    // cores que só se confirmam na frente pedem um pouco mais de tempo
    final waits = hidden.length + jumper.length;
    // o relógio cai em qualquer fase (cerca de uma em cada seis), nunca nas primeiras nem na estreia de um bloco
    final timed = id > 6 && k >= 3 && rules.nextInt(6) == 0;
    return Level(
      id: id,
      colors: colors,
      balls: balls,
      ice: ice,
      hidden: hidden,
      chameleon: chameleon,
      duo: duo,
      blink: blink,
      jumper: jumper,
      // na estreia todas as fases embaralham; depois, nas difíceis e em metade das médias
      shuffle:
          fresh == Mechanic.shuffle ||
          (open.contains(Mechanic.shuffle) && (tier == 2 || (tier == 1 && rules.nextInt(2) == 0))),
      speed: speed,
      path: tracks[(id - 1) % tracks.length],
      star3: (shots * .72 + waits * .7 + 5).round(),
      star2: (shots * 1.25 + waits + 8).round(),
      timeLimit: timed ? (shots * 1.45 + waits + 12).round() : 0,
    );
  }

  /// Mecânicas presentes nesta fase, para ensinar antes de jogar.
  Set<Mechanic> get mechanics => {
    if (ice.containsValue(1)) Mechanic.ice,
    if (hidden.isNotEmpty) Mechanic.hidden,
    if (colors > 3) Mechanic.color4,
    if (chameleon.isNotEmpty) Mechanic.chameleon,
    if (ice.containsValue(2)) Mechanic.thickIce,
    if (duo.isNotEmpty) Mechanic.duo,
    if (blink.isNotEmpty) Mechanic.blink,
    if (shuffle) Mechanic.shuffle,
    if (jumper.isNotEmpty) Mechanic.jumper,
    if (timeLimit > 0) Mechanic.timed,
  };

  /// Arcade: fila sem fim, que o jogo vai alimentando.
  factory Level.arcade() =>
      Level(id: 0, colors: 3, balls: const [], speed: 24, path: tracks[0], star3: 0, star2: 0, endless: true);

  final int id, colors, star3, star2;
  final List<int> balls;

  /// índice da bolinha -> camadas de gelo
  final Map<int, int> ice;
  final Set<int> hidden, chameleon, blink, jumper;

  /// índice da bolinha -> cor de dentro
  final Map<int, int> duo;

  /// Os botões de cor trocam de lugar durante a fase.
  final bool shuffle;
  final double speed;

  /// 0 = sem limite; senão, segundos para limpar a fase.
  final int timeLimit;
  final bool endless;

  /// Início (x, y) na boca do lançador, depois segmentos cúbicos de 6 números.
  final List<double> path;

  /// Comprimento da trilha, somando trechos curtos de cada curva.
  double get length {
    var total = 0.0, x = path[0], y = path[1];
    for (var i = 2; i + 5 < path.length; i += 6) {
      final x0 = x, y0 = y;
      for (var k = 1; k <= 40; k++) {
        final t = k / 40, u = 1 - t;
        final a = u * u * u, b = 3 * u * u * t, c = 3 * u * t * t, d = t * t * t;
        final nx = a * x0 + b * path[i] + c * path[i + 2] + d * path[i + 4];
        final ny = a * y0 + b * path[i + 1] + c * path[i + 3] + d * path[i + 5];
        total += sqrt((nx - x) * (nx - x) + (ny - y) * (ny - y));
        x = nx;
        y = ny;
      }
    }
    return total;
  }

  /// Cenário de 1 a 10. O arcade usa o do espaço.
  int get world => endless ? 7 : (id - 1) ~/ levelsPerWorld + 1;
}
