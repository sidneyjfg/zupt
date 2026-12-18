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

class _PlayScreenState extends State<PlayScreen> with WidgetsBindingObserver {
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
    if (widget.levelId == 1) widget.store.markSeen('tutorial');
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
    super.dispose();
  }

  void _onEvent(Event e) {
    final game = _game;
    final store = widget.store;
    react(store, e.kind);
    if (e.kind == Kind.hit) {
      store.track('pops', 1, quiet: true);
      if (game.streak > _streak) store.track('streak', _streak = game.streak, max: true, quiet: true);
    }
    if (e.kind != Kind.won && e.kind != Kind.lost) return;
    if (_level.endless) {
      _record = store.finishArcade(game.score, already: _paid) || _record;
      _coins = game.score ~/ 100;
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
                              onTap: () => game.fire(i),
                              child: Container(
                                width: _colors > 3 ? 78 : 92,
                                height: _colors > 3 ? 76 : 82,
                                decoration: c.box(radius: 99, border: 6),
                                child: colorblind ? CustomPaint(painter: Symbol2(i)) : null,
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
