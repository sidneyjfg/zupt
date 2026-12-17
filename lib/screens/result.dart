import 'package:flutter/material.dart';

import '../app/chrome.dart';
import '../app/ui.dart';
import '../core/ads.dart';
import '../core/store.dart';
import '../game/logic/game.dart';
import '../game/logic/level.dart';
import 'play.dart';
import 'settings.dart';
import 'shop.dart';

const _digits = TextStyle(fontWeight: FontWeight.w700, letterSpacing: 2, height: 1.2);

/// Vitória e derrota: abre por cima da fase, que fica congelada como terminou.
class ResultSheet extends StatelessWidget {
  const ResultSheet(this.store, this.game, this.coins, {super.key, this.record = false, this.onRevive});
  final Store store;
  final Game game;
  final int coins;

  /// Arcade: bateu o recorde.
  final bool record;

  /// Continuar vendo um anúncio; null esconde o botão.
  final VoidCallback? onRevive;

  @override
  Widget build(BuildContext context) {
    final won = game.won;
    final id = game.level.id;
    final endless = game.level.endless;
    final last = id >= levelCount;
    // venceu, mas só avança com 2 estrelas e, na troca de cenário, com o mínimo do cenário
    final missing = won && !last ? store.starsMissing(id + 1) : 0;
    final blocked = won && !last && (store.starsOf(id) < starsToPass || missing > 0);
    final again = !won || blocked;
    final nav = Navigator.of(context);

    Widget star(int n, double size, double lift) => Padding(
      padding: EdgeInsets.only(bottom: lift, left: 4, right: 4),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        // as estrelas entram uma depois da outra
        duration: Duration(milliseconds: 350 + n * 220),
        curve: Interval(n * 220 / (350 + n * 220), 1, curve: Motion.pop),
        builder: (_, k, child) => Transform.scale(scale: k, child: child),
        child: Icon(
          Icons.star_rounded,
          size: size,
          color: n < game.stars ? const Color(0xFFFFD11A) : const Color(0xFFD9D4EA),
          shadows: [
            Shadow(
              color: n < game.stars ? const Color(0xFFD96B00) : const Color(0xFF8F88A8),
              offset: const Offset(0, 6),
            ),
          ],
        ),
      ),
    );

    Widget line(String icon, String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        children: [
          Icn(icon, 34),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 17))),
          Text(value, style: _digits.copyWith(fontSize: 24)),
        ],
      ),
    );

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Motion.soft,
      builder: (context, k, child) => ColoredBox(
        color: ink.withValues(alpha: .45 * k),
        child: Opacity(
          opacity: k,
          child: Transform.translate(offset: Offset(0, 40 * (1 - k)), child: child),
        ),
      ),
      // o fundo não recebe toques
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: MediaQuery.paddingOf(context) + const EdgeInsets.fromLTRB(22, 14, 22, 20),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconKey('back', 'Voltar', nav.pop),
                  Container(
                    height: 46,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 26),
                    decoration: Candy.yellow.box(),
                    child: Text(endless ? 'Arcade' : 'Fase $id', style: white(20).copyWith(letterSpacing: 1.5)),
                  ),
                  IconKey('gear', 'Ajustes', () => nav.push(softRoute(SettingsScreen(store)))),
                ],
              ),
              const Spacer(),
              if (endless)
                const Icn('trophy', 120)
              else
                Semantics(
                  label: '${game.stars} estrelas',
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [star(0, 88, 0), star(1, 118, 20), star(2, 88, 0)],
                  ),
                ),
              const SizedBox(height: 10),
              Panel(
                child: Column(
                  children: [
                    Text(
                      endless
                          ? (record ? 'Novo recorde!' : 'Fim de jogo')
                          : (won ? 'Mandou bem!' : (game.timedOut ? 'Tempo esgotado' : 'Quase lá!')),
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                        color: won || record ? const Color(0xFF1E9E30) : const Color(0xFFD9620B),
                      ),
                    ),
                    const SizedBox(height: 8),
                    line('clock', 'Tempo', '${game.time.floor()}s'),
                    line('trophy', 'Pontos', '${game.score}'),
                    line('joker', 'Bolinhas estouradas', '${game.popped}'),
                    line('bomb', 'Melhor sequência', '${game.bestStreak}'),
                    line('heart', 'Vidas perdidas', '${game.damage}'),
                    if (endless) line('chest', 'Recorde', '${store.arcadeBest}'),
                    if (won || endless)
                      line('coin', 'Moedas ganhas', '+$coins')
                    else
                      line('lock', 'Faltaram', '${game.balls.length}'),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (blocked)
                Text(
                  store.starsOf(id) < starsToPass
                      ? 'Consiga 2 estrelas para avançar'
                      : 'Faltam $missing estrelas neste cenário. Melhore fases no mapa!',
                  textAlign: TextAlign.center,
                  style: white(17),
                ),
              const SizedBox(height: 6),
              if (onRevive != null) ...[
                CandyButton('▶ Continuar (anúncio)', color: Candy.blue, height: 54, fontSize: 20, onTap: onRevive),
                const SizedBox(height: 14),
              ],
              CandyButton(
                again ? 'Tentar de novo' : (last ? 'Voltar ao início' : 'Próxima fase'),
                color: again ? Candy.yellow : Candy.green,
                height: 62,
                fontSize: 26,
                onTap: () => Ads.afterLevel(id, () {
                  if (!again && last) {
                    nav.popUntil((r) => r.isFirst);
                  } else {
                    nav.pushReplacement(softRoute(PlayScreen(store, again ? id : id + 1)));
                  }
                }),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  if (!again) ...[
                    Expanded(
                      child: CandyButton(
                        'Jogar de novo',
                        color: Candy.blue,
                        height: 50,
                        fontSize: 18,
                        onTap: () => nav.pushReplacement(softRoute(PlayScreen(store, id))),
                      ),
                    ),
                    const SizedBox(width: 14),
                  ],
                  Expanded(
                    child: CandyButton(
                      'Loja',
                      color: Candy.purple,
                      height: 50,
                      fontSize: 18,
                      onTap: () => nav.push(softRoute(ShopScreen(store))),
                    ),
                  ),
                ],
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
