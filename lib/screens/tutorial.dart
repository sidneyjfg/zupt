import 'package:flutter/material.dart';

import '../app/ui.dart';
import '../game/logic/game.dart';
import '../game/logic/level.dart';
import '../game/view/zupt_game.dart';

/// Um passo de explicação sobre o jogo parado. [arrow] aponta para os botões logo abaixo;
/// [demo] mostra as bolinhas da mecânica, como aparecem na trilha.
typedef Tip = ({String icon, String title, String text, double y, bool arrow, List<Ball> demo});

Tip _tip(String icon, String title, String text, {double y = .4, bool arrow = false, List<Ball> demo = const []}) =>
    (icon: icon, title: title, text: text, y: y, arrow: arrow, demo: demo);

final tutorialTips = <Tip>[
  _tip('joker', 'Bolinhas na trilha', 'Elas descem até o canhão. Não deixe nenhuma chegar!', y: .15),
  _tip(
    'present',
    'Aperte a cor',
    'Toque no botão da cor da bolinha da frente, a mais próxima do canhão.',
    y: .55,
    arrow: true,
  ),
  _tip('heart', 'Cuidado', 'O tiro percorre a trilha. Cor errada ou bolinha na base custa uma vida.', y: .1),
  _tip('trophy', 'Estrelas', 'Seja rápido: é preciso 2 estrelas para abrir a próxima fase.'),
  _tip('bomb', 'Poderes', 'Bomba, câmera lenta, coringa e vida extra ficam aqui embaixo.', y: .9, arrow: true),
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
    demo: [Ball(0, 0, hidden: true), Ball(0, 0)],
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
    demo: [Ball(1, 0, chameleon: true), Ball(2, 0)],
  ),
  Mechanic.thickIce: _tip(
    'gem',
    'Novidade: gelo grosso',
    'Duas camadas: são três toques na mesma cor.',
    demo: [Ball(0, 0, ice: 2), Ball(0, 0, ice: 1), Ball(0, 0)],
  ),
  Mechanic.duo: _tip(
    'joker',
    'Novidade: duas cores',
    'Toque na cor de fora e depois na cor de dentro.',
    demo: [Ball(0, 0, inner: 2), Ball(2, 0)],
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
  ),
  Mechanic.jumper: _tip(
    'present',
    'Novidade: saltadora',
    'A bolinha com setas troca de lugar com a vizinha. Ela espera enquanto há tiro a caminho.',
    demo: [Ball(0, 0, jumper: true), Ball(2, 0)],
  ),
  Mechanic.timed: _tip('clock', 'Contra o relógio', 'Aqui o tempo anda para trás. Limpe a fila antes de ele zerar.'),
};

class _Demo extends StatefulWidget {
  const _Demo(this.balls, this.colorblind);
  final List<Ball> balls;
  final bool colorblind;

  @override
  State<_Demo> createState() => _DemoState();
}

class _DemoState extends State<_Demo> with SingleTickerProviderStateMixin {
  late final _spin = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: CustomPaint(
      size: Size(widget.balls.length * 64, 48),
      painter: _DemoPainter(widget.balls, widget.colorblind, _spin),
    ),
  );
}

class _DemoPainter extends CustomPainter {
  _DemoPainter(this.balls, this.colorblind, this.t) : super(repaint: t);
  final List<Ball> balls;
  final bool colorblind;
  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < balls.length; i++) {
      paintBall(canvas, Offset(32 + i * 64, 22), balls[i], t.value * 2.62, colorblind);
    }
  }

  @override
  bool shouldRepaint(_DemoPainter old) => old.balls != balls;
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
