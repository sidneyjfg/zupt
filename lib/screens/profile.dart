import 'package:flutter/material.dart';

import '../app/chrome.dart';
import '../app/ui.dart';
import '../core/store.dart';
import '../game/logic/game.dart';
import '../game/logic/level.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen(this.store, {super.key});
  final Store store;

  @override
  Widget build(BuildContext context) {
    Widget stat(String icon, String value, String label) => Expanded(
      child: Panel(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Icn(icon, 56),
            FittedBox(
              child: Text(value, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: 1)),
            ),
            Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Stage(
        bg: 'lagoa',
        veil: .4,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 30),
          child: Column(
            children: [
              TopBar(store, title: 'Meu perfil'),
              const SizedBox(height: 12),
              Row(
                children: [
                  stat('trophy', '${store.totalStars}/${levelCount * 3}', 'estrelas'),
                  const SizedBox(width: 16),
                  stat('chest', '${store.best}', 'melhor pontuação'),
                  const SizedBox(width: 16),
                  stat('clock', '${store.arcadeBest}', 'recorde arcade'),
                ],
              ),
              const SizedBox(height: 24),
              Panel(
                child: Column(
                  children: [
                    const Text('Meus poderes', style: TextStyle(fontSize: 19)),
                    for (final (p, icon, name) in [
                      (Power.bomb, 'bomb', 'Bomba'),
                      (Power.slow, 'clock', 'Câmera lenta'),
                      (Power.joker, 'joker', 'Coringa'),
                      (Power.life, 'heart', 'Vida extra'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Row(
                          children: [
                            Icn(icon, 44),
                            const SizedBox(width: 12),
                            Expanded(child: Text(name, style: const TextStyle(fontSize: 18))),
                            Text(
                              '×${store.power(p)}',
                              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: 1),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
