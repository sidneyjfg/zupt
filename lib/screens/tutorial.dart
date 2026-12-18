import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;

import '../app/ui.dart';
import '../game/logic/game.dart';
import '../game/logic/level.dart';
import '../game/view/zupt_game.dart';

/// Um passo de explicação sobre o jogo parado. [arrow] aponta para os botões logo abaixo;
/// [demo] mostra as bolinhas da mecânica, como aparecem na trilha.
typedef Tip = ({String icon, String title, String text, double y, bool arrow, List<Ball> demo, bool swap});

Tip _tip(
  String icon,
  String title,
  String text, {
  double y = .4,
  bool arrow = false,
  List<Ball> demo = const [],
  bool swap = false,
}) => (icon: icon, title: title, text: text, y: y, arrow: arrow, demo: demo, swap: swap);

/// Antes de jogar a fase 1: só o essencial; o resto se aprende apertando (lição guiada em play.dart).
final tutorialTips = <Tip>[
  _tip('joker', 'Bolinhas na trilha', 'Elas descem até o canhão. Não deixe nenhuma chegar!', y: .15),
  _tip('present', 'Vamos jogar', 'Eu aponto o botão certo e você toca nele.', y: .45),
];

/// Ensinada antes da primeira fase em que a mecânica aparece.
final mechanicTips = <Mechanic, Tip>{
  Mechanic.ice: _tip(
    'gem',
    'Novidade: gelo',
    'Dois toques na mesma cor: o primeiro quebra o gelo, o segundo estoura.',
    demo: [Ball(2, 0, ice: 1), Ball(2, 0)],
  ),
  Mechanic.hidden: _tip(
    'present',
    'Novidade: surpresa',
    'A cor da bolinha ? só aparece quando ela chega na frente. Espere para tocar.',
    demo: [Ball(0, 0), Ball(2, 0, hidden: true)],
  ),
  Mechanic.color4: _tip(
    'joker',
    'Novidade: quarta cor',
    'Agora existe a bolinha amarela, com um botão só dela.',
    demo: [Ball(0, 0), Ball(1, 0), Ball(2, 0), Ball(3, 0)],
  ),
  Mechanic.chameleon: _tip(
    'joker',
    'Novidade: camaleão',
    'Com o anel girando, a cor muda. Ela só para quando vira a da frente.',
    demo: [Ball(0, 0), Ball(1, 0, chameleon: true)],
  ),
  Mechanic.thickIce: _tip(
    'gem',
    'Novidade: gelo grosso',
    'Duas camadas: são três toques na mesma cor.',
    demo: [Ball(0, 0, ice: 2), Ball(2, 0)],
  ),
  Mechanic.duo: _tip(
    'joker',
    'Novidade: duas cores',
    'Toque na cor de fora e depois na cor de dentro.',
    demo: [Ball(0, 0, inner: 2), Ball(1, 0)],
  ),
  Mechanic.blink: _tip(
    'present',
    'Novidade: pisca-pisca',
    'A cor apaga por um instante. Guarde qual era antes de tocar.',
    demo: [Ball(1, 0, blink: true), Ball(2, 0, blink: true)],
  ),
  Mechanic.shuffle: _tip(
    'joker',
    'Novidade: botões trocados',
    'De tempos em tempos os botões mudam de lugar. Olhe a cor antes de apertar.',
    swap: true,
  ),
  Mechanic.jumper: _tip(
    'present',
    'Novidade: saltadora',
    'A bolinha com setas troca de lugar com a vizinha. Ela espera enquanto há tiro a caminho.',
    demo: [Ball(0, 0), Ball(1, 0, jumper: true), Ball(2, 0)],
  ),
  Mechanic.timed: _tip('clock', 'Contra o relógio', 'Aqui o tempo anda para trás. Limpe a fila antes de ele zerar.'),
};

/// Vídeo curto em loop: a própria regra do jogo (Game) rodando numa trilha reta, com tiros automáticos.
class _Demo extends StatefulWidget {
  const _Demo(this.balls, this.colorblind);
  final List<Ball> balls;
  final bool colorblind;

  @override
  State<_Demo> createState() => _DemoState();
}

class _DemoState extends State<_Demo> with SingleTickerProviderStateMixin {
  static const _w = 320.0, _h = 58.0;
  late final Ticker _ticker;
  final _paint = ValueNotifier(0);
  final _bursts = <(double, Color, double)>[]; // x, cor, idade
  late Game _game = _fresh();
  Duration _last = Duration.zero;
  double _wait = 0, _clock = 0, _end = 0;

  Game _fresh() {
    final b = widget.balls;
    _wait = b.any((x) => x.jumper) ? 3.6 : 1.1;
    _end = 0;
    return Game(
      Level(
        id: 0,
        colors: 4,
        balls: [for (final x in b) x.color],
        speed: 0,
        path: const [0, 0, 0, 100, 0, 200, 0, 300],
        star3: 0,
        star2: 0,
        ice: {
          for (var i = 0; i < b.length; i++)
            if (b[i].ice > 0) i: b[i].ice,
        },
        hidden: {
          for (var i = 0; i < b.length; i++)
            if (b[i].hidden) i,
        },
        chameleon: {
          for (var i = 0; i < b.length; i++)
            if (b[i].chameleon) i,
        },
        duo: {
          for (var i = 0; i < b.length; i++)
            if (b[i].inner != null) i: b[i].inner!,
        },
        blink: {
          for (var i = 0; i < b.length; i++)
            if (b[i].blink) i,
        },
        jumper: {
          for (var i = 0; i < b.length; i++)
            if (b[i].jumper) i,
        },
      ),
      random: Random(5),
    )..started = true;
  }

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_step)..start();
  }

  double _x(double d) => 34 + d * .95;

  void _step(Duration now) {
    final dt = min(.05, (now - _last).inMicroseconds / 1e6);
    _last = now;
    _clock += dt;
    final g = _game;
    g.step(dt);
    for (final e in g.drain()) {
      if (e.kind == Kind.hit || e.kind == Kind.crack || e.kind == Kind.ice) {
        _bursts.add((_x(e.d), e.kind == Kind.ice ? const Color(0xFFBFEFFF) : ballColors[e.color.clamp(0, 3)], 0));
      }
    }
    for (var i = 0; i < _bursts.length; i++) {
      _bursts[i] = (_bursts[i].$1, _bursts[i].$2, _bursts[i].$3 + dt);
    }
    _bursts.removeWhere((b) => b.$3 > .35);
    _wait -= dt;
    if (g.balls.isEmpty) {
      _end += dt;
      if (_end > 1.1) _game = _fresh();
    } else if (_wait <= 0 && g.shots.isEmpty && g.balls.first.d < 175) {
      g.fire(g.balls.first.color);
      _wait = .8;
    }
    _paint.value++;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _paint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: FittedBox(
      child: CustomPaint(size: const Size(_w, _h), painter: _DemoPainter(this)),
    ),
  );
}

class _DemoPainter extends CustomPainter {
  _DemoPainter(this.s) : super(repaint: s._paint);
  final _DemoState s;

  @override
  void paint(Canvas canvas, Size size) {
    const y = _DemoState._h / 2;
    canvas
      ..clipRect(Offset.zero & size)
      ..drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(30, y - 17, _DemoState._w - 30, 34), const Radius.circular(17)),
        Paint()..color = const Color(0x33A58FE0),
      )
      ..drawCircle(const Offset(20, y), 15, Paint()..color = ink);
    for (final b in s._game.balls.reversed) {
      paintBall(canvas, Offset(s._x(b.d + b.slide), y), b, s._clock * 2.6, s.widget.colorblind);
    }
    for (final shot in s._game.shots) {
      if (shot.d < 0) continue;
      canvas.drawCircle(
        Offset(s._x(shot.d), y),
        9,
        Paint()..color = shot.color < 0 ? Colors.white : ballColors[shot.color],
      );
    }
    for (final (x, c, age) in s._bursts) {
      canvas.drawCircle(
        Offset(x, y),
        18 + age * 70,
        Paint()
          ..color = c.withValues(alpha: 1 - age / .35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5,
      );
    }
  }

  @override
  bool shouldRepaint(_DemoPainter old) => false;
}

/// Três botões que trocam de lugar em loop.
class _SwapDemo extends StatefulWidget {
  const _SwapDemo();

  @override
  State<_SwapDemo> createState() => _SwapDemoState();
}

class _SwapDemoState extends State<_SwapDemo> with SingleTickerProviderStateMixin {
  late final _t = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: SizedBox(
      width: 240,
      height: 56,
      child: AnimatedBuilder(
        animation: _t,
        builder: (_, _) {
          // parado, desliza para a posição seguinte, parado de novo
          final k = Curves.easeInOut.transform(((_t.value * 2) % 1 - .25).clamp(0, .5) * 2);
          final phase = (_t.value * 2).floor();
          return Stack(
            children: [
              for (var i = 0; i < 3; i++)
                Positioned(
                  left: 8 + ((i + phase) % 3) * 80 + (((i + phase + 1) % 3) - ((i + phase) % 3)) * 80 * k,
                  top: 4,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: ballColors[i],
                      border: Border.all(color: Colors.white, width: 4),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}

class TipsOverlay extends StatefulWidget {
  const TipsOverlay(this.tips, this.onDone, {super.key, this.colorblind = false});
  final bool colorblind;
  final List<Tip> tips;
  final VoidCallback onDone;

  @override
  State<TipsOverlay> createState() => _TipsOverlayState();
}

class _TipsOverlayState extends State<TipsOverlay> {
  int _i = 0;

  void _next() => _i + 1 < widget.tips.length ? setState(() => _i++) : widget.onDone();

  @override
  Widget build(BuildContext context) {
    final tip = widget.tips[_i];
    final last = _i + 1 == widget.tips.length;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _next,
      child: ColoredBox(
        color: ink.withValues(alpha: .35),
        child: Padding(
          padding: MediaQuery.paddingOf(context) + const EdgeInsets.fromLTRB(30, 70, 30, 160),
          child: AnimatedAlign(
            alignment: Alignment(0, tip.y * 2 - 1),
            duration: Motion.screen,
            curve: Motion.soft,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSwitcher(
                  duration: Motion.screen,
                  child: Panel(
                    key: ValueKey(_i),
                    child: Column(
                      children: [
                        Icn(tip.icon, 62),
                        const SizedBox(height: 6),
                        Text(tip.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text(
                          tip.text,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500, height: 1.35),
                        ),
                        if (tip.demo.isNotEmpty) _Demo(tip.demo, widget.colorblind),
                        if (tip.swap) const _SwapDemo(),
                        const SizedBox(height: 14),
                        CandyButton(last ? 'Vamos lá' : 'Próximo', height: 50, fontSize: 20, onTap: _next),
                      ],
                    ),
                  ),
                ),
                if (tip.arrow)
                  const Icon(Icons.arrow_downward_rounded, size: 70, color: Color(0xFFFFD11A), shadows: outline),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
