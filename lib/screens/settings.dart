import 'package:flutter/material.dart';

import '../app/ui.dart';
import '../app/chrome.dart';
import '../core/store.dart';
import 'legal.dart';
import 'play.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen(this.store, {super.key});
  final Store store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => Stage(
      bg: 'jardim',
      veil: .5,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 30),
        child: Column(
          children: [
            Row(children: [IconKey('back', 'Voltar', () => Navigator.of(context).pop())]),
            const Bubble('Ajustes', 44),
            const SizedBox(height: 12),
            Panel(
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  children: [
                    for (final (key, label) in [
                      ('sound', 'Efeitos sonoros'),
                      ('vibrate', 'Vibração'),
                      ('colorblind', 'Modo daltônico'),
                    ])
                      SwitchListTile(
                        title: Text(
                          label,
                          style: const TextStyle(fontSize: 20, color: ink, fontWeight: FontWeight.w600),
                        ),
                        value: store.flag(key),
                        activeTrackColor: const Color(0xFF27B83A),
                        onChanged: (_) => store.toggle(key),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            const Panel(child: Text('O modo daltônico põe um símbolo em cada cor. Aparece nas bolinhas e nos botões.')),
            const SizedBox(height: 22),
            CandyButton(
              'Ver tutorial',
              height: 52,
              fontSize: 20,
              onTap: () => Navigator.of(context).push(softRoute(PlayScreen(store, 1, tutorial: true))),
            ),
            const SizedBox(height: 16),
            for (final (label, title, file) in [
              ('Política de privacidade', 'Privacidade', 'privacidade'),
              ('Termos de uso', 'Termos', 'termos'),
            ]) ...[
              CandyButton(
                label,
                color: Candy.blue,
                height: 52,
                fontSize: 20,
                onTap: () => Navigator.of(context).push(softRoute(LegalScreen(title, file))),
              ),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
    ),
  );
}
