import 'package:flame/game.dart' show GameWidget;
import 'package:flutter/material.dart';

import '../app/chrome.dart';
import '../app/ui.dart';
import '../core/ads.dart';
import '../core/feedback.dart';
import '../core/store.dart';
import '../game/logic/game.dart';
import '../game/logic/level.dart';
import '../game/view/zupt_game.dart';
import 'result.dart';
import 'settings.dart';
import 'tutorial.dart';

const _powerIcons = {Power.bomb: 'bomb', Power.slow: 'clock', Power.joker: 'joker', Power.life: 'heart'};

class PlayScreen extends StatefulWidget {
  const PlayScreen(this.store, this.levelId, {super.key, this.tutorial = false});
  final Store store;

  /// 1 a 500; 0 é o arcade.
  final int levelId;
  final bool tutorial;

  @override
  State<PlayScreen> createState() => _PlayScreenState();
}

// lição guiada: a fase para, o botão certo brilha e ela só segue quando o jogador toca nele
enum _K { color, bomb, joker, any }

typedef _Step = ({_K kind, String text});

const _colorNames = ['VERMELHO', 'VERDE', 'AZUL', 'AMARELO'];

class _PlayScreenState extends State<PlayScreen> with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final Level _level = widget.levelId == 0 ? Level.arcade() : Level.of(widget.levelId);
  late final Game _game = Game(_level);
  late final ZuptGame _view = ZuptGame(
    _game,
    onEvent: _onEvent,
    onTick: _onTick,
    colorblind: widget.store.flag('colorblind'),
    calm: Motion.off(context),
  )..hold = _tips.isNotEmpty;
  bool _paused = false, _result = false, _revived = false, _record = false;
  int _streak = 0, _coins = 0, _paid = 0, _colors = 3;
  final _count = ValueNotifier('3');
  final _pace = ValueNotifier<double>(0);
  late List<int> _order = _game.order;
  // o HUD só redesenha quando algum número muda
  final _hud = ValueNotifier<(int, int, int)>((maxLives, 0, 0));
  late List<Tip> _tips = _firstTips();
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))
    ..repeat(reverse: true);
  late final double _len = _level.length;
  List<_Step> _script = const [];

  /// 0 = esperando a bolinha chegar, 1 = fase parada pedindo o toque, 2 = esperando o resultado do toque.
  int _at = 0, _phase = 0;
  String? _note;

  List<_Step> _lessonFor() {
    final store = widget.store;
    if (widget.levelId == 1 && (widget.tutorial || !store.seen('tutorial'))) {
      return [
        (kind: _K.color, text: 'Toque no botão {cor}: ele estoura a bolinha da frente.'),
        (kind: _K.color, text: 'Isso! Agora o {cor}.'),
        (kind: _K.color, text: 'Mais uma: o {cor}. Cor errada custa uma vida!'),
      ];
    }
    if (widget.levelId == 3 && (widget.tutorial || !store.seen('powers'))) {
      store.lendPowers();
      return [
        (kind: _K.bomb, text: 'Poderes! A BOMBA voa e estoura 3 bolinhas. Toque nela.'),
        (kind: _K.joker, text: 'O CORINGA acerta qualquer cor. Toque nele...'),
        (kind: _K.any, text: '...e agora em qualquer botão de cor.'),
      ];
    }
    return const [];
  }

  _Step? get _step => _at < _script.length ? _script[_at] : null;
  bool get _asking => _step != null && _phase == 1;

  void _advance() {
    _at++;
    _phase = 0;
    if (_at >= _script.length) {
      widget.store.markSeen(widget.levelId == 1 ? 'tutorial' : 'powers');
      _note = widget.levelId == 1
          ? 'Agora é com você! Bolinha na base custa vida, e 2 estrelas abrem a próxima fase.'
          : 'Câmera lenta e Vida extra ficam aqui também. Compre mais na Loja!';
      Future<void>.delayed(const Duration(seconds: 7), () {
        if (mounted) setState(() => _note = null);
      });
    }
    setState(() {});
  }

  void _tapColor(int i) {
    final step = _step;
    if (step == null || _phase != 1) return _game.fire(i);
    final front = _game.balls.first.color;
    if (step.kind == _K.color && i != front) return setState(() => _note = 'Esse não! Toque no ${_colorNames[front]}.');
    if (step.kind != _K.color && step.kind != _K.any) return;
    _game
      ..freeze = false
      ..fire(i);
    _phase = 2;
    setState(() => _note = null);
  }

  bool _lit(int color) {
    final kind = _asking ? _step!.kind : null;
    return kind == _K.any || (kind == _K.color && _game.balls.isNotEmpty && _game.balls.first.color == color);
  }

  Widget _ring() => Positioned(
    left: -9,
    top: -9,
    right: -9,
    bottom: -9,
    child: IgnorePointer(
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (_, _) => DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: const Color(0xFFFFD11A), width: 4 + 3 * _pulse.value),
          ),
        ),
      ),
    ),
  );

  /// Tutorial na fase 1 e, antes de qualquer fase, o que ela tem e o jogador ainda não viu.
  List<Tip> _firstTips() {
    final store = widget.store;
    final tutorial = widget.levelId == 1 && (widget.tutorial || !store.seen('tutorial'));
    return [
      if (tutorial) ...tutorialTips,
      for (final m in _level.mechanics)
        if (!store.seen(m.name)) mechanicTips[m]!,
    ];
  }

  void _tipsDone() {
    for (final m in _level.mechanics) {
      widget.store.markSeen(m.name);
    }
    _view.hold = false;
    setState(() => _tips = const []);
  }

  void _onTick() {
    final left = _game.timeLeft;
    _hud.value = (_game.lives, left == null ? _game.time.floor() : left.ceil(), _game.score);
    _pace.value = _game.pace.roundToDouble();
    final g = _game;
    if (_step != null && _phase == 0 && g.started && _tips.isEmpty && !g.over && g.shots.isEmpty) {
      if (g.balls.isNotEmpty && g.balls.first.d < _len * .62) {
        _phase = 1;
        g.freeze = true;
        setState(() {});
      }
    }
    final c = _view.countdown;
    _count.value = _view.hold ? '' : (c > 0 ? '${c.ceil()}' : (c > -.7 ? 'Já!' : ''));
    // o arcade ganha um botão novo no meio da partida
    if (_game.colors != _colors || !identical(_game.order, _order)) {
      setState(() {
        _colors = _game.colors;
        _order = _game.order;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _colors = _level.colors;
    _script = _lessonFor();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _pause();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _hud.dispose();
    _count.dispose();
    _pace.dispose();
    _pulse.dispose();
    super.dispose();
  }

  void _onEvent(Event e) {
    final game = _game;
    final store = widget.store;
    react(store, e.kind);
    if (_phase == 2 && const {Kind.hit, Kind.boom, Kind.miss, Kind.crack, Kind.ice}.contains(e.kind)) _advance();
    if (e.kind == Kind.hit) {
      store.track('pops', 1, quiet: true);
      if (game.streak > _streak) store.track('streak', _streak = game.streak, max: true, quiet: true);
    }
    if (e.kind != Kind.won && e.kind != Kind.lost) return;
    if (_level.endless) {
      _record = store.finishArcade(game.score, already: _paid) || _record;
      _coins = game.score ~/ 500;
      _paid = game.score;
      store.track('arcade', game.score, max: true);
    } else if (game.won) {
      _coins = store.finishLevel(widget.levelId, game.stars, game.score);
      store.track('wins', 1);
      if (game.stars == 3) store.track('fast', 1);
    } else {
      _coins = 0;
    }
    // espera o último estouro, congela a fase e abre o resultado por cima
    Future<void>.delayed(const Duration(milliseconds: 750), () {
      if (!mounted || !game.over) return;
      _view.pauseEngine();
      setState(() => _result = true);
    });
  }

  void _revive() => Ads.showRewarded(() {
    if (!mounted) return;
    _game.revive();
    _view
      ..countdown = 3
      ..resumeEngine();
    _game.started = false;
    setState(() {
      _result = false;
      _revived = true;
    });
  });

  void _pause() {
    if (_paused || _result || _tips.isNotEmpty || _game.over) return;
    _view.pauseEngine();
    setState(() => _paused = true);
  }

  void _resume() {
    _view.resumeEngine();
    setState(() => _paused = false);
  }

  // depuração: nível, velocidade e atalho para pular de fase; remover com Store.debugTools
  void _go(int id) {
    if (id < 1 || id > levelCount) return;
    widget.store.debugJump(id);
    Navigator.of(context).pushReplacement(softRoute(PlayScreen(widget.store, id)));
  }

  Widget _debug() {
    const s = TextStyle(color: Colors.white, fontSize: 10, height: 1.2, decoration: TextDecoration.none);
    final id = widget.levelId;
    Widget b(String t, int to) => GestureDetector(
      onTap: () => _go(to),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        margin: const EdgeInsets.only(right: 4),
        color: const Color(0x66000000),
        child: Text(t, style: s),
      ),
    );
    return ValueListenableBuilder(
      valueListenable: _pace,
      builder: (_, now, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'fase $id · base ${_level.speed.toStringAsFixed(1)} · agora ${now.round()} px/s · ${_level.balls.length} bolas'
            '${_level.timeLimit > 0 ? ' · ${_level.timeLimit.round()}s' : ''}',
            style: s,
          ),
          if (id > 0) Row(children: [b('◀ −1', id - 1), b('+1 ▶', id + 1), b('+10 ▶▶', id + 10), b('+50', id + 50)]),
        ],
      ),
    );
  }

  void _use(Power p) {
    final step = _step;
    if (step != null && _phase == 1) {
      final ok = (step.kind == _K.bomb && p == Power.bomb) || (step.kind == _K.joker && p == Power.joker);
      if (!ok || !_game.use(p)) return;
      widget.store.spendPower(p);
      if (step.kind == _K.bomb) {
        _game.freeze = false;
        _phase = 2;
      } else {
        _at++; // o coringa fica armado e a fase segue parada até o toque na cor
      }
      return setState(() {});
    }
    // só gasta se o jogo aceitou o poder
    if (widget.store.power(p) > 0 && _game.use(p)) widget.store.spendPower(p);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final game = _game;
    final bg = scenes[_level.world - 1];
    final colorblind = widget.store.flag('colorblind');
    return PopScope(
      canPop: _paused || game.over,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _pause();
      },
      child: Builder(
        builder: (context) => Stage(
          bg: bg,
          full: true,
          child: Builder(
            builder: (context) {
              final safe = MediaQuery.paddingOf(context);
              return Stack(
                children: [
                  Positioned.fill(child: GameWidget(game: _view)),
                  if (!_result)
                    Positioned(
                      left: 10,
                      right: 10,
                      top: safe.top + 14,
                      child: ValueListenableBuilder(valueListenable: _hud, builder: (_, v, _) => _top(v)),
                    ),
                  Positioned(
                    left: 18,
                    right: 18,
                    bottom: safe.bottom + 66,
                    height: 90,
                    child: Stack(
                      children: [
                        for (final (i, c, name) in [
                          (0, Candy.red, 'vermelho'),
                          (1, Candy.green, 'verde'),
                          (2, Candy.blue, 'azul'),
                          if (_colors > 3) (3, Candy.yellow, 'amarelo'),
                        ])
                          // desliza para o novo lugar quando os botões embaralham
                          AnimatedAlign(
                            key: ValueKey(i),
                            alignment: Alignment(_order.indexOf(i) * 2 / (_colors - 1) - 1, 1),
                            duration: Motion.screen,
                            curve: Motion.soft,
                            child: Press(
                              instant: true,
                              label: 'Disparar $name',
                              onTap: () => _tapColor(i),
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Container(
                                    width: _colors > 3 ? 78 : 92,
                                    height: _colors > 3 ? 76 : 82,
                                    decoration: c.box(radius: 99, border: 6),
                                    child: colorblind ? CustomPaint(painter: Symbol2(i)) : null,
                                  ),
                                  if (_lit(i)) _ring(),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: safe.bottom + 6,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final p in Power.values)
                          Padding(padding: const EdgeInsets.symmetric(horizontal: 7), child: _powerButton(p)),
                      ],
                    ),
                  ),
                  Positioned.fill(child: IgnorePointer(child: _countdown())),
                  if (_asking || _note != null)
                    Positioned(
                      left: 22,
                      right: 22,
                      bottom: safe.bottom + 176,
                      child: IgnorePointer(
                        child: Panel(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                          child: Text(
                            _note ?? _step!.text.replaceAll('{cor}', _colorNames[game.balls.first.color]),
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600, height: 1.3, color: ink),
                          ),
                        ),
                      ),
                    ),
                  if (Store.debugTools && !_result) Positioned(left: 6, top: safe.top + 2, child: _debug()),
                  if (_paused) Positioned.fill(child: _pauseSheet()),
                  if (_tips.isNotEmpty) Positioned.fill(child: TipsOverlay(_tips, _tipsDone, colorblind: colorblind)),
                  if (_result)
                    Positioned.fill(
                      child: ResultSheet(
                        widget.store,
                        game,
                        _coins,
                        record: _record,
                        onRevive: game.lost && !_revived && Ads.rewardedReady ? _revive : null,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _countdown() => ValueListenableBuilder(
    valueListenable: _count,
    builder: (_, text, _) => AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      switchInCurve: Motion.pop,
      transitionBuilder: (child, a) => FadeTransition(
        opacity: a,
        child: ScaleTransition(scale: a, child: child),
      ),
      child: text.isEmpty
          ? const SizedBox()
          : Center(
              key: ValueKey(text),
              // Fredoka: os algarismos da Modak se fecham e não dá para ler
              child: Text(text, style: white(120).copyWith(color: const Color(0xFFFFD11A))),
            ),
    ),
  );

  Widget _top((int, int, int) v) {
    final (lives, time, score) = v;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Semantics(
              label: '$lives vidas',
              child: Chip2(
                children: [
                  for (var i = 0; i < (lives > maxLives ? lives : maxLives); i++)
                    AnimatedOpacity(
                      opacity: i < lives ? 1 : .22,
                      duration: Motion.screen,
                      child: const Icn('heart', 24),
                    ),
                ],
              ),
            ),
            Chip2(children: [Text(_level.endless ? 'Arcade' : 'Fase ${widget.levelId}')]),
            Chip2(
              children: [
                const Icn('clock', 26),
                const SizedBox(width: 4),
                Text(
                  '${time}s',
                  style: TextStyle(color: _level.timeLimit > 0 && time <= 10 ? const Color(0xFFFF6A6F) : null),
                ),
              ],
            ),
            IconKey('pause', 'Pausar', _pause, size: 48),
          ],
        ),
        const SizedBox(height: 8),
        Chip2(children: [const Icn('trophy', 24), const SizedBox(width: 4), Text('$score')]),
      ],
    );
  }

  Widget _powerButton(Power p) {
    final count = widget.store.power(p);
    final armed = _game.jokerArmed && p == Power.joker;
    return Press(
      label: 'Usar ${_powerIcons[p]}, restam $count',
      onTap: () => _use(p),
      child: Opacity(
        opacity: count > 0 ? 1 : .45,
        child: SizedBox(
          width: 60,
          height: 46,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (_asking &&
                  ((_step!.kind == _K.bomb && p == Power.bomb) || (_step!.kind == _K.joker && p == Power.joker)))
                _ring(),
              Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: armed ? const Color(0xFFFFE14A) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [BoxShadow(color: Color(0xFFA58FE0), offset: Offset(0, 4))],
                ),
                child: Icn(_powerIcons[p]!, 38),
              ),
              Positioned(
                right: -6,
                top: -8,
                child: CircleAvatar(
                  radius: 11,
                  backgroundColor: const Color(0xFFE3202F),
                  child: Text('$count', style: const TextStyle(color: Colors.white, fontSize: 12)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pauseSheet() {
    final nav = Navigator.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Motion.screen,
      curve: Motion.pop,
      builder: (_, k, child) => ColoredBox(
        color: ink.withValues(alpha: .65 * k.clamp(0, 1)),
        child: Transform.scale(scale: .9 + .1 * k, child: child),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Bubble('Pausado', 52),
            const SizedBox(height: 14),
            Panel(
              child: Column(
                children: [
                  CandyButton('Continuar', onTap: _resume),
                  const SizedBox(height: 18),
                  CandyButton(
                    'Reiniciar',
                    color: Candy.yellow,
                    onTap: () => nav.pushReplacement(softRoute(PlayScreen(widget.store, widget.levelId))),
                  ),
                  const SizedBox(height: 18),
                  CandyButton(
                    'Ajustes',
                    color: Candy.blue,
                    onTap: () async {
                      await nav.push(softRoute(SettingsScreen(widget.store)));
                      if (mounted) setState(() => _view.colorblind = widget.store.flag('colorblind'));
                    },
                  ),
                  const SizedBox(height: 18),
                  CandyButton('Sair da fase', color: Candy.purple, onTap: nav.pop),
                  const SizedBox(height: 6),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
