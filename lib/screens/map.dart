import 'package:flutter/material.dart';

import '../app/chrome.dart';
import '../app/ui.dart';
import '../core/store.dart';
import '../game/logic/level.dart';
import 'play.dart';
import 'settings.dart';

// posições das 10 fases dentro de um trecho do mapa (390 x 900), de baixo para cima
const _spots = [
  Offset(110, 830), Offset(270, 760), Offset(200, 675), Offset(85, 600), Offset(190, 520), //
  Offset(295, 445), Offset(200, 370), Offset(110, 290), Offset(230, 215), Offset(195, 110),
];

/// Mapa rolável: a fase 1 fica embaixo.
class MapScreen extends StatelessWidget {
  const MapScreen(this.store, {super.key});
  final Store store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final segment = (store.current - 1) ~/ 10;
      return Stage(
        bg: (store.current - 1) < levelsPerWorld ? 'mapa' : scenes[(store.current - 1) ~/ levelsPerWorld],
        full: true,
        child: WithNav(
          store: store,
          tab: Tab2.map,
          child: Stack(
            children: [
              ListView.builder(
                reverse: true,
                controller: ScrollController(initialScrollOffset: segment * 900),
                padding: const EdgeInsets.only(bottom: 96),
                itemCount: levelCount ~/ 10,
                itemExtent: 900,
                itemBuilder: (context, w) => _segment(context, w),
              ),
              if (Store.debugTools)
                Positioned(left: 14, top: MediaQuery.paddingOf(context).top + 66, child: _jump(context)),
              Positioned(
                left: 14,
                right: 14,
                top: MediaQuery.paddingOf(context).top + 14,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconKey('back', 'Voltar', () => Navigator.of(context).maybePop()),
                    Wallet(store),
                    IconKey('gear', 'Ajustes', () => Navigator.of(context).push(softRoute(SettingsScreen(store)))),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );

  // depuração: abre direto a fase escolhida (libera as anteriores); remover com Store.debugTools
  Widget _jump(BuildContext context) => Wrap(
    spacing: 4,
    children: [
      for (final id in const [1, 26, 51, 101, 151, 201, 251, 301, 351, 401, 451, 500])
        GestureDetector(
          onTap: () {
            store.debugJump(id);
            Navigator.of(context).push(softRoute(PlayScreen(store, id)));
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
            color: const Color(0xAA000000),
            child: Text(
              '$id',
              style: const TextStyle(color: Colors.white, fontSize: 12, decoration: TextDecoration.none),
            ),
          ),
        ),
    ],
  );

  Widget _segment(BuildContext context, int w) {
    // cada trecho tem 10 fases; o cenário muda a cada 5 trechos
    final world = w * 10 ~/ levelsPerWorld;
    final image = world == 0 ? 'mapa' : scenes[world];
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: Image.asset('assets/images/$image.jpg', fit: BoxFit.cover)),
        const Positioned.fill(child: CustomPaint(painter: _Road())),
        Positioned(
          left: 90,
          right: 90,
          bottom: 6,
          child: Container(
            height: 38,
            alignment: Alignment.center,
            decoration: Candy.purple.box(),
            child: Text(
              store.starsMissing(w * 10 + 1) > 0
                  ? '${sceneNames[world]} · faltam ${store.starsMissing(w * 10 + 1)} estrelas'
                  : '${sceneNames[world]} · ${w * 10 + 1} a ${w * 10 + 10}',
              style: white(16),
            ),
          ),
        ),
        for (var i = 0; i < 10; i++) _node(context, w * 10 + i + 1, _spots[i]),
      ],
    );
  }

  Widget _node(BuildContext context, int id, Offset at) {
    final stars = store.starsOf(id);
    final now = id == store.current;
    final locked = !store.unlocked(id);
    return Positioned(
      left: at.dx - 36,
      top: at.dy - 52,
      width: 72,
      child: Column(
        children: [
          SizedBox(
            height: 22,
            child: stars == 0
                ? null
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var s = 1; s <= 3; s++)
                        Icon(
                          Icons.star_rounded,
                          size: 24,
                          color: s <= stars ? const Color(0xFFFFD11A) : const Color(0xFFD9D4EA),
                          shadows: const [Shadow(color: Color(0xFF8A4A1D), offset: Offset(0, 2))],
                        ),
                    ],
                  ),
          ),
          Press(
            label: locked ? 'Fase $id bloqueada' : 'Fase $id',
            onTap: locked ? null : () => Navigator.of(context).push(softRoute(PlayScreen(store, id))),
            child: Container(
              width: 60,
              height: 54,
              alignment: Alignment.center,
              decoration: locked
                  ? BoxDecoration(
                      color: const Color(0xFFEDE9FA),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: const Color(0xFF8A4A1D), width: 4),
                    )
                  : (now ? Candy.green : Candy.blue).box(radius: 99, border: 4),
              child: locked
                  ? const Icn('lock', 30)
                  : ExcludeSemantics(child: Text('$id', style: white(id > 99 ? 18 : 24))),
            ),
          ),
        ],
      ),
    );
  }
}

class _Road extends CustomPainter {
  const _Road();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(150, 900);
    var last = const Offset(150, 900);
    for (final p in [..._spots, const Offset(150, 0)]) {
      final mid = (last.dy + p.dy) / 2;
      path.cubicTo(last.dx, mid, p.dx, mid, p.dx, p.dy);
      last = p;
    }
    Paint stroke(double w, Color c) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..color = c;
    canvas
      ..drawPath(path, stroke(42, const Color(0xFFC98D46)))
      ..drawPath(path, stroke(32, const Color(0xFFFFE3A3)));
  }

  @override
  bool shouldRepaint(_Road old) => false;
}
