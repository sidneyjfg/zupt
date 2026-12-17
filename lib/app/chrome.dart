/// Cabeçalho (voltar, carteira) e menu inferior.
library;

import 'package:flutter/material.dart';

import '../core/store.dart';
import '../screens/home.dart';
import '../screens/map.dart';
import '../screens/prizes.dart';
import '../screens/settings.dart';
import '../screens/shop.dart';
import 'ui.dart';

class Wallet extends StatelessWidget {
  const Wallet(this.store, {super.key});
  final Store store;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (icon, value) in [('coin', store.coins), ('gem', store.gems)])
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Press(
            label: '$value, abrir loja',
            onTap: () => Navigator.of(context).push(softRoute(ShopScreen(store))),
            child: Chip2(
              children: [
                Icn(icon, 30),
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 36),
                  child: Text('$value', textAlign: TextAlign.center),
                ),
                const Icon(Icons.add_circle, color: Color(0xFF45D64F), size: 22),
              ],
            ),
          ),
        ),
    ],
  );
}

class IconKey extends StatelessWidget {
  const IconKey(this.icon, this.label, this.onTap, {super.key, this.size = 52});
  final String icon, label;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) => Press(onTap: onTap, label: label, child: Icn(icon, size));
}

class TopBar extends StatelessWidget {
  const TopBar(this.store, {super.key, this.title});
  final Store store;
  final String? title;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconKey('back', 'Voltar', () => Navigator.of(context).maybePop()),
          Wallet(store),
          IconKey('gear', 'Ajustes', () => Navigator.of(context).push(softRoute(SettingsScreen(store)))),
        ],
      ),
      if (title != null) Bubble(title!, 44),
    ],
  );
}

enum Tab2 {
  shop('stall', 'Loja'),
  map('map', 'Mapa'),
  home('house', 'Início'),
  prizes('gift', 'Prêmios');

  const Tab2(this.icon, this.label);
  final String icon, label;
}

class BottomNav extends StatefulWidget {
  const BottomNav(this.store, this.active, {super.key});
  final Store store;
  final Tab2 active;

  @override
  State<BottomNav> createState() => _BottomNavState();
}

class _BottomNavState extends State<BottomNav> with SingleTickerProviderStateMixin {
  late final _float = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Motion.off(context) ? _float.stop() : _float.repeat(reverse: true);
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  void _go(Tab2 tab) {
    if (tab == widget.active) return;
    final nav = Navigator.of(context)..popUntil((r) => r.isFirst);
    final page = switch (tab) {
      Tab2.shop => ShopScreen(widget.store),
      Tab2.map => MapScreen(widget.store),
      Tab2.prizes => PrizesScreen(widget.store),
      Tab2.home => null,
    };
    // a raiz é sempre o painel
    if (page != null) nav.push(softRoute(page));
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 100,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 14,
          right: 14,
          bottom: 12,
          height: 70,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.white, Color(0xFFECE4FF)],
              ),
              borderRadius: BorderRadius.circular(99),
              boxShadow: const [
                BoxShadow(color: Color(0xFFA58FE0), offset: Offset(0, 6)),
                BoxShadow(color: Color(0x73140832), offset: Offset(0, 14), blurRadius: 22),
              ],
            ),
          ),
        ),
        Positioned(
          left: 14,
          right: 14,
          bottom: 14,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [for (final tab in Tab2.values) Expanded(child: _item(tab, tab == widget.active))],
          ),
        ),
      ],
    ),
  );

  Widget _item(Tab2 tab, bool on) {
    Widget icon = Icn(tab.icon, on ? 48 : 44);
    if (on) {
      icon = AnimatedBuilder(
        animation: _float,
        builder: (_, child) =>
            Transform.translate(offset: Offset(0, -3 * Curves.easeInOut.transform(_float.value)), child: child),
        child: Container(
          width: 62,
          height: 62,
          alignment: Alignment.center,
          decoration: Candy.purple.box(radius: 99, border: 4),
          child: icon,
        ),
      );
    }
    return Press(
      label: tab.label,
      onTap: () => _go(tab),
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            SizedBox(height: on ? 8 : 2),
            Text(tab.label, style: TextStyle(fontSize: 13, color: on ? const Color(0xFF7A1FE0) : ink)),
          ],
        ),
      ),
    );
  }
}

/// Tela com menu inferior por cima do conteúdo.
class WithNav extends StatelessWidget {
  const WithNav({super.key, required this.store, required this.tab, required this.child});
  final Store store;
  final Tab2 tab;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(child: child),
      Positioned(left: 0, right: 0, bottom: 0, child: BottomNav(store, tab)),
    ],
  );
}

/// Atalho usado pelo painel.
void openHomeTab(BuildContext context, Store store, Tab2 tab) {
  final page = switch (tab) {
    Tab2.shop => ShopScreen(store),
    Tab2.map => MapScreen(store),
    Tab2.prizes => PrizesScreen(store),
    Tab2.home => HomeScreen(store),
  };
  Navigator.of(context).push(softRoute(page));
}
