/// Peças visuais compartilhadas. Todas as telas são desenhadas em um palco de 390x844.
library;

import 'dart:math';

import 'package:flutter/material.dart';

const ink = Color(0xFF2B1255);

/// Um cenário a cada 50 fases.
const scenes = ['campo', 'lagoa', 'jardim', 'deserto', 'neve', 'doce', 'espaco', 'caverna', 'ceu', 'vulcao'];
const sceneNames = ['Campo', 'Lagoa', 'Vale', 'Deserto', 'Neve', 'Doces', 'Espaço', 'Caverna', 'Céu', 'Vulcão'];
const ballColors = [Color(0xFFFF3B47), Color(0xFF33D649), Color(0xFF1E9BFF), Color(0xFFFFD11A)];

abstract final class Motion {
  static const press = Duration(milliseconds: 120);
  static const screen = Duration(milliseconds: 300);
  static const soft = Curves.easeOutCubic;
  static const pop = Curves.easeOutBack;
  static bool off(BuildContext c) => MediaQuery.of(c).disableAnimations;
}

/// Troca de tela com fade e leve deslize.
Route<T> softRoute<T>(Widget page) => PageRouteBuilder<T>(
  transitionDuration: Motion.screen,
  reverseTransitionDuration: Motion.screen,
  pageBuilder: (_, _, _) => page,
  transitionsBuilder: (_, a, _, child) {
    final curve = CurvedAnimation(parent: a, curve: Motion.soft);
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, .04), end: Offset.zero).animate(curve),
        child: child,
      ),
    );
  },
);

/// Fundo em tela cheia + conteúdo com 390 de largura e a altura que o aparelho tiver (mínimo 844).
/// Com [full] o conteúdo vai até as bordas e desconta sozinho o recorte da câmera.
class Stage extends StatelessWidget {
  const Stage({super.key, required this.bg, this.veil = 0, this.full = false, required this.child});
  final String bg;
  final double veil;
  final bool full;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: ink,
    body: Stack(
      fit: StackFit.expand,
      children: [
        if (bg.isNotEmpty) Image.asset('assets/images/$bg.jpg', fit: BoxFit.cover),
        if (veil > 0) ColoredBox(color: ink.withValues(alpha: veil)),
        LayoutBuilder(
          builder: (context, box) {
            final scale = min(box.maxWidth / 390, box.maxHeight / 844);
            final media = MediaQuery.of(context);
            final inset = media.padding / scale;
            return FittedBox(
              child: SizedBox(
                width: 390,
                height: box.maxHeight / scale,
                child: MediaQuery(
                  data: media.copyWith(padding: inset),
                  child: DefaultTextStyle(
                    style: const TextStyle(
                      fontFamily: 'Fredoka',
                      color: ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                    child: full ? child : Padding(padding: inset, child: child),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    ),
  );
}

/// Símbolo de cada cor no modo daltônico (bolinhas e botões).
void paintSymbol(Canvas canvas, Offset p, double s, int color) {
  final paint = Paint()..color = Colors.white;
  switch (color) {
    case 0:
      canvas.drawCircle(p, s * .8, paint);
    case 1:
      canvas.drawPath(
        Path()..addPolygon([p + Offset(0, -s), p + Offset(s, s * .8), p + Offset(-s, s * .8)], true),
        paint,
      );
    case 2:
      canvas.drawRect(Rect.fromCircle(center: p, radius: s * .75), paint);
    default:
      canvas.drawPath(
        Path()..addPolygon([p + Offset(0, -s), p + Offset(s, 0), p + Offset(0, s), p + Offset(-s, 0)], true),
        paint,
      );
  }
}

class Symbol2 extends CustomPainter {
  const Symbol2(this.color);
  final int color;

  @override
  void paint(Canvas canvas, Size size) => paintSymbol(canvas, size.center(Offset.zero), 15, color);

  @override
  bool shouldRepaint(Symbol2 old) => old.color != color;
}

/// Prêmio resgatado: aparece no meio, sobe e some.
void showReward(BuildContext context, String icon, String text) {
  final overlay = Overlay.of(context);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 1600),
        onEnd: () => entry.remove(),
        builder: (_, t, child) {
          final grow = Motion.pop.transform((t / .25).clamp(0, 1));
          final leave = Curves.easeInCubic.transform(((t - .7) / .3).clamp(0, 1));
          return Opacity(
            opacity: 1 - leave,
            child: Transform.translate(
              offset: Offset(0, -120 * leave),
              child: Transform.scale(scale: grow, child: child),
            ),
          );
        },
        child: Center(
          child: Container(
            padding: const EdgeInsets.fromLTRB(40, 20, 40, 14),
            decoration: BoxDecoration(color: const Color(0xEB2B1255), borderRadius: BorderRadius.circular(40)),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset('assets/images/icons/$icon.png', width: 120, height: 120),
                  Text(text, style: white(40).copyWith(fontFamily: 'Fredoka', letterSpacing: 1.5)),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  overlay.insert(entry);
}

class Icn extends StatelessWidget {
  const Icn(this.name, this.size, {super.key});
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) =>
      Image.asset('assets/images/icons/$name.png', width: size, height: size, filterQuality: FilterQuality.medium);
}

/// Afunda levemente ao toque.
class Press extends StatefulWidget {
  const Press({super.key, required this.onTap, required this.child, this.label, this.instant = false});
  final VoidCallback? onTap;
  final Widget child;
  final String? label;

  /// Dispara no toque (botões de cor), sem esperar soltar.
  final bool instant;

  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool _down = false;
  void _set(bool v) => setState(() => _down = v);

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.label,
    onTap: widget.onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTapDown: (_) {
        _set(true);
        if (widget.instant) widget.onTap?.call();
      },
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.instant ? null : widget.onTap,
      child: AnimatedScale(scale: _down ? .93 : 1, duration: Motion.press, curve: Motion.soft, child: widget.child),
    ),
  );
}

enum Candy {
  green(Color(0xFF7DEA4F), Color(0xFF27B83A), Color(0xFF14791F)),
  purple(Color(0xFFB45CFF), Color(0xFF7A1FE0), Color(0xFF4B0F93)),
  blue(Color(0xFF4CC4FF), Color(0xFF1479E8), Color(0xFF0A4A9C)),
  yellow(Color(0xFFFFE14A), Color(0xFFFFAB0F), Color(0xFFB96A00)),
  red(Color(0xFFFF6A6F), Color(0xFFE3202F), Color(0xFF93101C));

  const Candy(this.top, this.bottom, this.shade);
  final Color top, bottom, shade;

  BoxDecoration box({double radius = 22, double border = 3}) => BoxDecoration(
    gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [top, bottom]),
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: Colors.white, width: border),
    boxShadow: [
      BoxShadow(color: shade, offset: const Offset(0, 6)),
      const BoxShadow(color: Color(0x59140832), offset: Offset(0, 10), blurRadius: 16),
    ],
  );
}

const outline = [
  Shadow(color: ink, offset: Offset(-1.6, -1.6)),
  Shadow(color: ink, offset: Offset(1.6, -1.6)),
  Shadow(color: ink, offset: Offset(-1.6, 1.6)),
  Shadow(color: ink, offset: Offset(1.6, 1.6)),
  Shadow(color: ink, offset: Offset(0, 4)),
];

TextStyle white(double size) =>
    TextStyle(color: Colors.white, fontSize: size, fontWeight: FontWeight.w700, shadows: outline);

class Bubble extends StatelessWidget {
  const Bubble(this.text, this.size, {super.key, this.color = Colors.white});
  final Color color;
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: TextStyle(
      fontFamily: 'Modak',
      color: color,
      fontSize: size,
      height: 1.15,
      letterSpacing: size * .06,
      shadows: outline,
    ),
  );
}

class CandyButton extends StatelessWidget {
  const CandyButton(
    this.text, {
    super.key,
    this.onTap,
    this.color = Candy.green,
    this.height = 62,
    this.fontSize = 24,
    this.child,
  });
  final String text;
  final VoidCallback? onTap;
  final Candy color;
  final double height, fontSize;
  final Widget? child;

  @override
  Widget build(BuildContext context) => Press(
    onTap: onTap,
    label: text,
    child: ExcludeSemantics(
      child: Container(
        height: height,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: color.box(),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: child ?? Text(text, style: white(fontSize)),
        ),
      ),
    ),
  );
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.radius = 30});
  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white, Color(0xFFF1ECFF)],
      ),
      borderRadius: BorderRadius.circular(radius),
      boxShadow: const [
        BoxShadow(color: Color(0xFFB7A6E6), offset: Offset(0, 7)),
        BoxShadow(color: Color(0x66140832), offset: Offset(0, 14), blurRadius: 24),
      ],
    ),
    child: child,
  );
}

/// Pílula escura do HUD (vidas, tempo, moedas).
class Chip2 extends StatelessWidget {
  const Chip2({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    height: 38,
    padding: const EdgeInsets.symmetric(horizontal: 9),
    decoration: BoxDecoration(
      color: const Color(0xD11E0A46),
      borderRadius: BorderRadius.circular(99),
      border: Border.all(color: Colors.white, width: 2),
    ),
    child: DefaultTextStyle.merge(
      style: const TextStyle(color: Colors.white),
      child: Row(mainAxisSize: MainAxisSize.min, children: children),
    ),
  );
}
