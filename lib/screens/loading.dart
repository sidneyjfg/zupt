import 'package:flutter/material.dart';

import '../app/logo.dart';
import '../app/ui.dart';
import '../core/store.dart';
import 'home.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen(this.store, {super.key, required this.warmUp});
  final Store store;
  final Future<void> Function() warmUp;

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.wait([
        widget.warmUp(),
        precacheImage(const AssetImage('assets/images/jardim.jpg'), context),
        Future<void>.delayed(const Duration(milliseconds: 1600)),
      ]);
      if (mounted) Navigator.of(context).pushReplacement(softRoute(HomeScreen(widget.store)));
    });
  }

  @override
  Widget build(BuildContext context) => Stage(
    bg: 'jardim',
    veil: .25,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(36, 0, 36, 70),
      child: Column(
        children: [
          const Expanded(child: Center(child: ZuptLogo())),
          Container(
            height: 28,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: ink,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: Colors.white, width: 3),
            ),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 1600),
              curve: Curves.easeInOut,
              builder: (_, v, _) => FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: v,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: const Color(0xFF45D64F), borderRadius: BorderRadius.circular(99)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Bubble('Carregando...', 28),
        ],
      ),
    ),
  );
}
