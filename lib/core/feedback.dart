import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/services.dart';

import '../game/logic/game.dart';
import 'store.dart';

/// Som e vibração de cada evento do jogo, respeitando os ajustes.
void react(Store store, Kind kind) {
  final sound = switch (kind) {
    Kind.fire || Kind.power => 'shot',
    Kind.hit => 'pop',
    Kind.crack => 'crack',
    Kind.boom => 'boom',
    Kind.miss || Kind.leak || Kind.lost => 'miss',
    Kind.won => 'win',
  };
  if (store.flag('sound')) FlameAudio.play('$sound.wav').ignore();
  if (!store.flag('vibrate')) return;
  switch (kind) {
    case Kind.hit:
      HapticFeedback.lightImpact();
    case Kind.miss || Kind.leak:
      HapticFeedback.heavyImpact();
    case Kind.won:
      HapticFeedback.mediumImpact();
    case Kind.boom:
      HapticFeedback.heavyImpact();
    case Kind.crack:
      HapticFeedback.selectionClick();
    case Kind.fire || Kind.power || Kind.lost:
      break;
  }
}
