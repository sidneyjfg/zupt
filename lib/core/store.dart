/// Progresso, carteira, poderes, missões e ajustes, salvos no aparelho como um único JSON.
library;

import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/logic/game.dart';
import '../game/logic/level.dart';

enum Period {
  day('Hoje'),
  week('Semana'),
  month('Mês');

  const Period(this.label);
  final String label;

  /// Identifica o período atual; quando muda, o progresso zera.
  String id(DateTime now) => switch (this) {
    Period.day => now.toIso8601String().substring(0, 10),
    // a segunda-feira da semana
    Period.week => DateTime(now.year, now.month, now.day - (now.weekday - 1)).toIso8601String().substring(0, 10),
    Period.month => now.toIso8601String().substring(0, 7),
  };
}

class Mission {
  const Mission(this.period, this.key, this.icon, this.name, this.goal, this.reward);
  final Period period;
  final String key, icon, name;
  final int goal, reward;
}

const missions = [
  Mission(Period.day, 'pops', 'joker', 'Estoure 50 bolinhas', 50, 20),
  Mission(Period.day, 'fast', 'clock', 'Vença com 3 estrelas', 1, 25),
  Mission(Period.day, 'streak', 'trophy', 'Faça 10 acertos seguidos', 10, 30),
  Mission(Period.week, 'pops', 'joker', 'Estoure 400 bolinhas', 400, 80),
  Mission(Period.week, 'wins', 'chest', 'Vença 15 fases', 15, 100),
  Mission(Period.week, 'fast', 'clock', 'Consiga 3 estrelas 10 vezes', 10, 120),
  Mission(Period.month, 'pops', 'joker', 'Estoure 2000 bolinhas', 2000, 300),
  Mission(Period.month, 'wins', 'chest', 'Vença 60 fases', 60, 400),
  Mission(Period.month, 'arcade', 'trophy', 'Faça 5000 pontos no arcade', 5000, 500),
];

const dailyGifts = ['coin', 'coin', 'present', 'joker', 'coin', 'bomb', 'gem'];

/// Um baú a cada 15 estrelas, alternando o prêmio.
const starsPerChest = 15;

/// Para avançar: 2 estrelas na fase anterior e, na troca de cenário, [worldGate] das 150 do cenário atual.
const starsToPass = 2, worldGate = 120;
const chestRewards = [(Power.life, 'heart'), (Power.bomb, 'bomb'), (Power.slow, 'clock'), (Power.joker, 'joker')];

class Store extends ChangeNotifier {
  Store([this._prefs, Map<String, dynamic>? data]) : _d = {..._defaults(), ...?data};

  static Future<Store> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('zupt');
    return Store(p, raw == null ? null : jsonDecode(raw) as Map<String, dynamic>);
  }

  static Map<String, dynamic> _defaults() => {
    'coins': 100,
    'gems': 0,
    'best': 0,
    'arcade': 0,
    'stars': <String, dynamic>{},
    'powers': <String, dynamic>{'bomb': 2, 'slow': 1, 'joker': 3, 'life': 1},
    'sound': true,
    'vibrate': true,
    'colorblind': false,
    'giftDay': 0,
    'giftDate': '',
    'periods': <String, dynamic>{},
    'chests': 0,
    'seen': <String, dynamic>{},
    'orders': <dynamic>[],
  };

  final SharedPreferences? _prefs;
  final Map<String, dynamic> _d;

  void _save({bool notify = true}) {
    _prefs?.setString('zupt', jsonEncode(_d));
    if (notify) notifyListeners();
  }

  int get coins => _d['coins'] as int;
  int get gems => _d['gems'] as int;
  int get best => _d['best'] as int;
  int get arcadeBest => _d['arcade'] as int;
  Map<String, dynamic> get _stars => _d['stars'] as Map<String, dynamic>;
  int starsOf(int id) => (_stars['$id'] as int?) ?? 0;
  int get totalStars => _stars.values.fold(0, (a, b) => a + (b as int));
  int worldStars(int world) =>
      List.generate(levelsPerWorld, (i) => starsOf((world - 1) * levelsPerWorld + i + 1)).fold(0, (a, b) => a + b);

  /// A fase mais adiante que está liberada.
  int get current {
    var id = 1;
    while (id < levelCount && starsOf(id) >= starsToPass && starsMissing(id + 1) == 0) {
      id++;
    }
    return id;
  }

  bool unlocked(int id) => id <= current;

  /// Tutorial dos poderes: garante uma bomba e um coringa para o jogador experimentar.
  void lendPowers() {
    for (final p in [Power.bomb, Power.joker]) {
      if (power(p) == 0) _addPower(p, 1);
    }
    _save();
  }

  /// Só para testes: libera a fase [id] dando 3 estrelas nas anteriores (Ajustes). Remover antes de publicar.
  static const debugTools = bool.fromEnvironment('ZUPT_DEBUG');
  void debugJump(int id) {
    for (var i = 1; i < id; i++) {
      if (starsOf(i) < 3) _stars['$i'] = 3;
    }
    _save();
  }

  /// Estrelas que faltam no cenário anterior para abrir a fase [id] (só na primeira de cada cenário).
  int starsMissing(int id) {
    if (id <= 1 || (id - 1) % levelsPerWorld != 0) return 0;
    return max(0, worldGate - worldStars((id - 1) ~/ levelsPerWorld));
  }

  bool flag(String key) => _d[key] as bool;
  void toggle(String key) {
    _d[key] = !flag(key);
    _save();
  }

  /// Avisos já mostrados (tutorial, mecânica nova).
  bool seen(String key) => (_d['seen'] as Map)[key] == true;
  void markSeen(String key) {
    (_d['seen'] as Map)[key] = true;
    _save();
  }

  int power(Power p) => ((_d['powers'] as Map)[p.name] as int?) ?? 0;
  void _addPower(Power p, int n) => (_d['powers'] as Map)[p.name] = power(p) + n;

  bool spendPower(Power p) {
    if (power(p) <= 0) return false;
    _addPower(p, -1);
    _save();
    return true;
  }

  bool buyPower(Power p, int price) {
    if (coins < price) return false;
    _d['coins'] = coins - price;
    _addPower(p, 1);
    _save();
    return true;
  }

  bool buyCoins(int gemPrice, int amount) {
    if (gems < gemPrice) return false;
    _d['gems'] = gems - gemPrice;
    _d['coins'] = coins + amount;
    _save();
    return true;
  }

  void addCoins(int n) {
    _d['coins'] = coins + n;
    _save();
  }

  /// Gemas de uma compra; o mesmo pedido nunca credita duas vezes.
  bool grantGems(String order, int amount) {
    final orders = _d['orders'] as List;
    if (orders.contains(order)) return false;
    orders.add(order);
    _d['gems'] = gems + amount;
    _save();
    return true;
  }

  /// Devolve as moedas ganhas (10 por estrela nova).
  int finishLevel(int id, int stars, int score) {
    final gain = max(0, stars - starsOf(id)) * 10;
    if (gain > 0) {
      _d['coins'] = coins + gain;
      _stars['$id'] = stars;
    }
    if (score > best) _d['best'] = score;
    _save();
    return gain;
  }

  /// Devolve true se bateu o recorde; rende 1 moeda a cada 500 pontos.
  /// [already] é o que esta mesma partida já rendeu antes de uma segunda chance.
  bool finishArcade(int score, {int already = 0}) {
    final record = score > arcadeBest;
    if (record) _d['arcade'] = score;
    _d['coins'] = coins + score ~/ 500 - already ~/ 500;
    _save();
    return record;
  }

  // Missões por período
  Map _period(Period p) {
    final all = _d['periods'] as Map;
    final id = p.id(DateTime.now());
    final old = all[p.name] as Map?;
    if (old != null && old['id'] == id) return old;
    return all[p.name] = <String, dynamic>{'id': id, 'progress': <String, dynamic>{}, 'claimed': <String, dynamic>{}};
  }

  int progress(Mission m) => ((_period(m.period)['progress'] as Map)[m.key] as int? ?? 0).clamp(0, m.goal);
  bool claimed(Mission m) => (_period(m.period)['claimed'] as Map)[m.key] == true;
  bool claimable(Mission m) => !claimed(m) && progress(m) >= m.goal;

  /// `max` guarda o maior valor (sequência, pontos); senão soma.
  /// [quiet] grava sem redesenhar as telas que ficam por trás da fase.
  void track(String key, int value, {bool max = false, bool quiet = false}) {
    for (final period in Period.values) {
      final p = _period(period)['progress'] as Map;
      final old = p[key] as int? ?? 0;
      p[key] = max ? (value > old ? value : old) : old + value;
    }
    _save(notify: !quiet);
  }

  void claim(Mission m) {
    if (!claimable(m)) return;
    (_period(m.period)['claimed'] as Map)[m.key] = true;
    _d['coins'] = coins + m.reward;
    _save();
  }

  // Baús de estrelas
  int get chestsClaimed => _d['chests'] as int;
  bool get chestReady => totalStars >= (chestsClaimed + 1) * starsPerChest;
  (Power, String) get nextChest => chestRewards[chestsClaimed % chestRewards.length];

  void claimChest() {
    if (!chestReady) return;
    _addPower(nextChest.$1, 1);
    _d['chests'] = chestsClaimed + 1;
    _save();
  }

  // Presente diário (ciclo de 7 dias)
  bool get giftReady => _d['giftDate'] != Period.day.id(DateTime.now());
  int get giftDay => (_d['giftDay'] as int) % 7;

  void claimGift() {
    if (!giftReady) return;
    switch (dailyGifts[giftDay]) {
      case 'joker':
        _addPower(Power.joker, 1);
      case 'bomb':
        _addPower(Power.bomb, 1);
      case 'gem':
        _d['gems'] = gems + 5;
      case 'present':
        _addPower(Power.slow, 1);
      default:
        _d['coins'] = coins + 20;
    }
    _d['giftDay'] = giftDay + 1;
    _d['giftDate'] = Period.day.id(DateTime.now());
    _save();
  }
}
