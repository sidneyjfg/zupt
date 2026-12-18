import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/services.dart';

import '../game/logic/game.dart';
import 'store.dart';

// três tocadores fixos por som: FlameAudio.play cria um novo a cada vez e nunca o descarta
const _perSound = 3;
final _voices = <String, List<Future<AudioPlayer>>>{};
final _turn = <String, int>{};

Future<AudioPlayer> _voice(String file) async {
  final player = AudioPlayer()
    ..audioCache = FlameAudio.audioCache
    // sem isto cada tocador consulta a posição a cada quadro
    ..positionUpdater = null;
  await player.setAudioContext(AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build());
  await player.setPlayerMode(PlayerMode.lowLatency);
  await player.setReleaseMode(ReleaseMode.stop);
  await player.setSource(AssetSource(file));
  return player;
}

Future<void> _play(String sound) async {
  final voices = _voices.putIfAbsent(sound, () => [for (var i = 0; i < _perSound; i++) _voice('$sound.wav')]);
  final turn = _turn[sound] = ((_turn[sound] ?? -1) + 1) % _perSound;
  final player = await voices[turn];
  await player.stop();
  await player.resume();
}

/// Som e vibração de cada evento do jogo, respeitando os ajustes.
void react(Store store, Kind kind) {
  final sound = switch (kind) {
    Kind.fire || Kind.power => 'shot',
    Kind.hit => 'pop',
    Kind.crack => 'crack',
    Kind.ice => 'ice',
    Kind.boom => 'boom',
    Kind.miss || Kind.leak || Kind.lost => 'miss',
    Kind.won => 'win',
  };
  if (store.flag('sound')) _play(sound).ignore();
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
    case Kind.crack || Kind.ice:
      HapticFeedback.selectionClick();
    case Kind.fire || Kind.power || Kind.lost:
      break;
  }
}
