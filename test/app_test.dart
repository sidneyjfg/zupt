import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zupt/core/store.dart';
import 'package:zupt/game/logic/game.dart';
import 'package:zupt/screens/home.dart';
import 'package:zupt/screens/legal.dart';
import 'package:zupt/screens/map.dart';
import 'package:zupt/screens/prizes.dart';
import 'package:zupt/screens/profile.dart';
import 'package:zupt/screens/result.dart';
import 'package:zupt/game/logic/level.dart';
import 'package:zupt/screens/settings.dart';
import 'package:zupt/screens/shop.dart';

void main() {
  test('compras, fases e presente diário mudam a carteira', () {
    final store = Store()..addCoins(200); // a carteira nova começa com 100
    expect(store.buyPower(Power.bomb, 150), isTrue);
    expect(store.coins, 150);
    expect(store.buyPower(Power.life, 200), isFalse);
    store.finishLevel(1, 2, 900);
    store.finishLevel(1, 1, 100); // repetir pior não muda nada
    expect((store.starsOf(1), store.current, store.best, store.coins), (2, 2, 900, 170));
    store.claimGift();
    store.claimGift();
    expect(store.coins, 190);
  });

  test('missões, baú de estrelas, arcade e compra repetida', () {
    final store = Store();
    store.track('pops', 60);
    final daily = missions.firstWhere((m) => m.period == Period.day && m.key == 'pops');
    final weekly = missions.firstWhere((m) => m.period == Period.week && m.key == 'pops');
    expect((store.claimable(daily), store.claimable(weekly), store.progress(weekly)), (true, false, 60));
    store
      ..claim(daily)
      ..claim(daily);
    expect((store.coins, store.claimed(daily)), (120, true));

    for (var id = 1; id <= 5; id++) {
      store.finishLevel(id, 3, 0);
    }
    expect(store.chestReady, isTrue);
    final lives = store.power(Power.life);
    store.claimChest();
    expect((store.power(Power.life), store.chestReady), (lives + 1, false));

    final before = store.coins;
    expect(store.finishArcade(550), isTrue);
    store.finishArcade(900, already: 550);
    expect((store.coins - before, store.arcadeBest), (1, 900));

    expect((store.grantGems('a', 20), store.grantGems('a', 20), store.gems), (true, false, 20));
    expect((store.buyCoins(10, 500), store.buyCoins(25, 1500), store.gems), (true, false, 10));
  });

  test('só avança com 2 estrelas e o mínimo do cenário', () {
    final store = Store();
    store.finishLevel(1, 1, 0);
    expect((store.current, store.unlocked(2)), (1, false));
    for (var id = 1; id <= 50; id++) {
      store.finishLevel(id, 2, 0);
    }
    expect((store.current, store.unlocked(51), store.starsMissing(51)), (50, false, worldGate - 100));
    for (var id = 1; id <= 20; id++) {
      store.finishLevel(id, 3, 0);
    }
    expect((store.current, store.unlocked(51)), (51, true));
  });

  testWidgets('as telas de menu abrem sem estourar o layout', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = Store();
    Game finished(int fire) {
      final g = Game(
        const Level(
          id: 1,
          colors: 3,
          balls: [1],
          speed: 200,
          path: [0, 0, 0, 200, 0, 400, 0, 600],
          star3: 14,
          star2: 22,
        ),
      )..started = true;
      for (var i = 0; i < 400 && !g.over; i++) {
        if (g.shots.isEmpty) g.fire(fire);
        g.step(.05);
      }
      return g;
    }

    for (final screen in [
      HomeScreen(store),
      MapScreen(store),
      ShopScreen(store),
      PrizesScreen(store),
      ProfileScreen(store),
      SettingsScreen(store),
      const LegalScreen('Privacidade', 'privacidade'),
      Material(child: ResultSheet(store, finished(1), 120)),
      Material(child: ResultSheet(store, finished(0), 0)),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(390, 844), disableAnimations: true),
            child: screen,
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull, reason: '${screen.runtimeType}');
    }
  });
}
