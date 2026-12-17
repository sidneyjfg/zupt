import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/chrome.dart';
import '../app/ui.dart';

/// Política de privacidade e termos, lidos de assets/legal (funciona sem internet).
class LegalScreen extends StatelessWidget {
  const LegalScreen(this.title, this.file, {super.key});
  final String title, file;

  @override
  Widget build(BuildContext context) => Stage(
    bg: 'jardim',
    veil: .5,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
      child: Column(
        children: [
          Row(children: [IconKey('back', 'Voltar', () => Navigator.of(context).pop())]),
          Bubble(title, 36),
          const SizedBox(height: 12),
          Expanded(
            child: Panel(
              child: FutureBuilder(
                future: rootBundle.loadString('assets/legal/$file.txt'),
                builder: (_, text) => SingleChildScrollView(
                  child: Text(
                    text.data ?? '',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, height: 1.45),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
