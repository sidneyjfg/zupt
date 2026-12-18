import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/ads.dart';
import 'core/billing.dart';
import 'core/store.dart';
import 'screens/loading.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  final store = await Store.load();
  Ads.init();
  Billing.instance.start(store).ignore();
  runApp(
    MaterialApp(
      title: 'Zupt',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Fredoka', useMaterial3: true),
      home: LoadingScreen(
        store,
        warmUp: () => FlameAudio.audioCache.loadAll([
          'shot.wav',
          'pop.wav',
          'miss.wav',
          'win.wav',
          'boom.wav',
          'crack.wav',
          'ice.wav',
        ]),
      ),
    ),
  );
}
