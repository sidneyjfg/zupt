import 'package:flutter/material.dart';

import '../app/chrome.dart';
import '../app/ui.dart';
import '../core/billing.dart';
import '../core/store.dart';
import '../game/logic/game.dart';

const _powers = [
  (Power.bomb, 'bomb', 'Bomba', 'Voa e estoura 3', 150),
  (Power.slow, 'clock', 'Câmera lenta', 'Fila lenta por 8 s', 120),
  (Power.joker, 'joker', 'Coringa', 'Acerta qualquer cor', 100),
  (Power.life, 'heart', 'Vida extra', 'Mais uma vida', 200),
];

/// Poderes custam moedas, moedas custam gemas, gemas se compram na Play Store.
class ShopScreen extends StatefulWidget {
  const ShopScreen(this.store, {super.key});
  final Store store;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  int _tab = 0;

  void _say(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 2)));

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Stage(
        bg: 'lagoa',
        veil: .35,
        child: WithNav(
          store: store,
          tab: Tab2.shop,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 100),
            child: Column(
              children: [
                TopBar(store, title: 'Loja'),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final (i, label) in ['Poderes', 'Gemas', 'Moedas'].indexed)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: AnimatedOpacity(
                            opacity: _tab == i ? 1 : .6,
                            duration: Motion.press,
                            child: CandyButton(
                              label,
                              color: Candy.yellow,
                              height: 46,
                              fontSize: 18,
                              onTap: () => setState(() => _tab = i),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: Motion.screen,
                    child: KeyedSubtree(
                      key: ValueKey(_tab),
                      child: _tab == 0 ? _powerList() : (_tab == 1 ? _gemPacks() : _coinPacks()),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _powerList() => Column(
    children: [
      for (final (power, icon, name, desc, price) in _powers)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Panel(
            radius: 24,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Row(
              children: [
                Icn(icon, 58),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontSize: 18)),
                      Text(
                        '$desc · tem ${widget.store.power(power)}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 92,
                  child: CandyButton(
                    'Comprar $name por $price moedas',
                    height: 42,
                    onTap: () {
                      if (!widget.store.buyPower(power, price)) _say('Faltam moedas');
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icn('coin', 24),
                        Text('$price', style: white(16)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );

  /// Gemas vêm da Play Store (dinheiro real); moedas se trocam por gemas.
  Widget _gemPacks() => ListenableBuilder(
    listenable: Billing.instance,
    builder: (context, _) => _grid([
      for (final entry in gemPacks.entries)
        _pack('gem', '${entry.value}', Billing.instance.products[entry.key]?.price ?? 'Indisponível', () {
          if (Billing.instance.products.containsKey(entry.key)) {
            Billing.instance.buy(entry.key);
          } else {
            _say('A loja ainda não está disponível neste aparelho');
            Billing.instance.refresh().ignore();
          }
        }),
    ]),
  );

  Widget _coinPacks() => _grid([
    for (final (price, amount) in [(10, 500), (25, 1500), (60, 4000), (130, 10000)])
      _pack('coin', '$amount', '$price gemas', () {
        if (widget.store.buyCoins(price, amount)) {
          showReward(context, 'coin', '+$amount');
        } else {
          _say('Faltam gemas');
        }
      }),
  ]);

  Widget _grid(List<Widget> children) => GridView.count(
    crossAxisCount: 2,
    mainAxisSpacing: 18,
    crossAxisSpacing: 18,
    childAspectRatio: .95,
    children: children,
  );

  Widget _pack(String icon, String qty, String price, VoidCallback buy) => Panel(
    radius: 24,
    padding: const EdgeInsets.all(10),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        Icn(icon, 70),
        Text(qty, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: 1)),
        CandyButton(price, height: 38, fontSize: 15, onTap: buy),
      ],
    ),
  );
}
