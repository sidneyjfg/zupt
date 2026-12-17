import 'package:flutter/material.dart';

import '../app/chrome.dart';
import '../app/ui.dart';
import '../core/store.dart';
import '../game/logic/level.dart';
import 'play.dart';
import 'profile.dart';
import 'settings.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen(this.store, {super.key});
  final Store store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: store, builder: (context, _) => _build(context));

  Widget _build(BuildContext context) {
    final level = store.current;
    final world = (level - 1) ~/ levelsPerWorld + 1;
    final stars = store.worldStars(world);
    void open(Widget page) => Navigator.of(context).push(softRoute(page));

    Widget side(String icon, String tag, Candy color, Tab2 to, [int badge = 0]) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Press(
        label: tag,
        onTap: () => openHomeTab(context, store, to),
        child: ExcludeSemantics(
          child: SizedBox(
            width: 80,
            height: 90,
            child: Stack(
              alignment: Alignment.topCenter,
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 70,
                  height: 70,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFF1ECFF),
                    border: Border.fromBorderSide(BorderSide(color: Colors.white, width: 3)),
                    boxShadow: [BoxShadow(color: Color(0xFF6A4BB0), offset: Offset(0, 5))],
                  ),
                  child: Icn(icon, 52),
                ),
                if (badge > 0)
                  Positioned(
                    right: 2,
                    top: -2,
                    child: CircleAvatar(
                      radius: 12,
                      backgroundColor: const Color(0xFFE3202F),
                      child: Text('$badge', style: const TextStyle(color: Colors.white, fontSize: 13)),
                    ),
                  ),
                Positioned(
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 1),
                    decoration: color.box(radius: 99, border: 2),
                    child: Text(tag, style: white(13)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final ready = missions.where(store.claimable).length + (store.chestReady ? 1 : 0);

    return Stage(
      bg: scenes[world - 1],
      child: WithNav(
        store: store,
        tab: Tab2.home,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 118),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Press(
                    label: 'Meu perfil',
                    onTap: () => open(ProfileScreen(store)),
                    child: Container(
                      width: 50,
                      height: 50,
                      padding: const EdgeInsets.all(4),
                      decoration: Candy.blue.box(radius: 16),
                      child: const Icn('house', 36),
                    ),
                  ),
                  Wallet(store),
                  IconKey('gear', 'Ajustes', () => open(SettingsScreen(store))),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                height: 56,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: Candy.blue.box(),
                child: Row(
                  children: [
                    const Icn('trophy', 40),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            LinearProgressIndicator(
                              value: stars / (levelsPerWorld * 3),
                              minHeight: 26,
                              color: const Color(0xFF45D64F),
                              backgroundColor: const Color(0xFF0A3A7C),
                            ),
                            Text('$stars/${levelsPerWorld * 3} estrelas', style: white(14)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icn('chest', 42),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        side(
                          'present',
                          store.giftReady ? 'Pegar' : 'Amanhã',
                          Candy.red,
                          Tab2.prizes,
                          store.giftReady ? 1 : 0,
                        ),
                        side('trophy', 'Missões', Candy.purple, Tab2.prizes, ready),
                      ],
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        side('joker', 'Poderes', Candy.purple, Tab2.shop),
                        Press(
                          label: 'Modo arcade',
                          onTap: () => open(PlayScreen(store, 0)),
                          child: ExcludeSemantics(
                            child: Container(
                              width: 76,
                              padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
                              decoration: Candy.yellow.box(radius: 24),
                              child: Column(
                                children: [
                                  const Icn('clock', 40),
                                  Text('Arcade', style: white(15)),
                                  Text('${store.arcadeBest}', style: white(12)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 34),
                child: CandyButton(
                  'Jogar fase $level',
                  color: Candy.purple,
                  height: 92,
                  onTap: () => open(PlayScreen(store, level)),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Fase $level', style: white(38).copyWith(height: 1.1)),
                      Text(
                        store.starsOf(level) >= starsToPass && level < levelCount
                            ? 'Faltam ${store.starsMissing(level + 1)} estrelas para o próximo cenário'
                            : 'Mundo $world · ${sceneNames[world - 1]}',
                        style: white(16),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
