import 'package:flutter/material.dart';

import '../app/chrome.dart';
import '../app/ui.dart';
import '../core/store.dart';

class PrizesScreen extends StatefulWidget {
  const PrizesScreen(this.store, {super.key});
  final Store store;

  @override
  State<PrizesScreen> createState() => _PrizesScreenState();
}

class _PrizesScreenState extends State<PrizesScreen> {
  Period _period = Period.day;
  Store get store => widget.store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => Stage(
      bg: 'jardim',
      veil: .5,
      child: WithNav(
        store: store,
        tab: Tab2.prizes,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 92),
          child: Column(
            children: [
              TopBar(store, title: 'Prêmios'),
              const SizedBox(height: 6),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  clipBehavior: Clip.hardEdge,
                  children: [_gifts(), const SizedBox(height: 20), _chest(), const SizedBox(height: 20), _missions()],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _gifts() {
    // depois de pegar, o dia de hoje é o anterior ao próximo
    final today = store.giftReady ? store.giftDay : (store.giftDay + 6) % 7;
    return Panel(
      child: Column(
        children: [
          Text('Presente diário · dia ${today + 1} de 7'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [for (var i = 0; i < 7; i++) _day(i, today, i < today || (i == today && !store.giftReady))],
          ),
          const SizedBox(height: 14),
          Opacity(
            opacity: store.giftReady ? 1 : .5,
            child: CandyButton(
              store.giftReady ? 'Pegar presente' : 'Resgatado! Volte amanhã',
              height: 46,
              fontSize: 18,
              onTap: () {
                if (!store.giftReady) return;
                final icon = dailyGifts[store.giftDay];
                store.claimGift();
                showReward(context, icon, switch (icon) {
                  'coin' => '+20',
                  'gem' => '+5',
                  _ => '+1',
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _day(int i, int today, bool done) => Semantics(
    label: 'Dia ${i + 1}${done ? ', resgatado' : ''}',
    child: SizedBox(
      width: 68,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(
            opacity: done ? .45 : 1,
            child: Container(
              width: 68,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: i == today ? const Color(0xFFFFD11A) : const Color(0xFFE6DEFB),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Icn(dailyGifts[i], 36),
                  Text('Dia ${i + 1}', style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ),
          // o visto carimba em cima do quadrado já resgatado
          AnimatedScale(
            scale: done ? 1 : 0,
            duration: Motion.screen,
            curve: Motion.pop,
            child: const Icon(Icons.check_circle_rounded, size: 46, color: Color(0xFF1FB335), shadows: outline),
          ),
        ],
      ),
    ),
  );

  Widget _bar(double value, Color color) => LinearProgressIndicator(
    value: value.clamp(0, 1),
    minHeight: 12,
    borderRadius: BorderRadius.circular(99),
    color: color,
    backgroundColor: const Color(0xFFD8CDF5),
  );

  Widget _chest() {
    final goal = (store.chestsClaimed + 1) * starsPerChest;
    final have = (store.totalStars - store.chestsClaimed * starsPerChest).clamp(0, starsPerChest);
    final (_, icon) = store.nextChest;
    return Panel(
      child: Row(
        children: [
          const Icn('chest', 52),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Baú de estrelas', style: TextStyle(fontSize: 16)),
                const SizedBox(height: 4),
                _bar(have / starsPerChest, const Color(0xFFFFAB0F)),
                Text(
                  store.chestReady ? 'Pronto para abrir!' : '${store.totalStars} de $goal estrelas',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 84,
            child: Opacity(
              opacity: store.chestReady ? 1 : .45,
              child: CandyButton(
                'Abrir baú',
                height: 46,
                color: Candy.yellow,
                onTap: () {
                  if (!store.chestReady) return;
                  store.claimChest();
                  showReward(context, icon, '+1');
                },
                child: Icn(icon, 34),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _missions() => Panel(
    padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
    child: Column(
      children: [
        Row(
          children: [
            for (final p in Period.values)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: AnimatedOpacity(
                    opacity: _period == p ? 1 : .5,
                    duration: Motion.press,
                    child: CandyButton(
                      p.label,
                      color: Candy.purple,
                      height: 38,
                      fontSize: 15,
                      onTap: () => setState(() => _period = p),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        for (final m in missions.where((m) => m.period == _period)) _mission(m),
      ],
    ),
  );

  Widget _mission(Mission m) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Row(
      children: [
        Icn(m.icon, 42),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(m.name, style: const TextStyle(fontSize: 14)),
              const SizedBox(height: 4),
              _bar(store.progress(m) / m.goal, const Color(0xFF27B83A)),
              Text('${store.progress(m)} de ${m.goal}', style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 86,
          child: Opacity(
            opacity: store.claimable(m) || store.claimed(m) ? 1 : .45,
            child: CandyButton(
              'Receber ${m.reward} moedas',
              height: 40,
              onTap: () {
                if (!store.claimable(m)) return;
                store.claim(m);
                showReward(context, 'coin', '+${m.reward}');
              },
              child: store.claimed(m)
                  ? const Icon(Icons.check_rounded, color: Colors.white, size: 30, shadows: outline)
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icn('coin', 22),
                        Text('${m.reward}', style: white(15)),
                      ],
                    ),
            ),
          ),
        ),
      ],
    ),
  );
}
