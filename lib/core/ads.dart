/// Anúncios (AdMob). Sem internet ou sem anúncio carregado, o jogo segue normal.
library;

import 'dart:io';

import 'package:google_mobile_ads/google_mobile_ads.dart';

// Blocos de TESTE do Google. Antes de publicar, trocar pelos da conta AdMob (e o id do app no AndroidManifest).
const _interstitialId = String.fromEnvironment(
  'ADMOB_INTERSTITIAL',
  defaultValue: 'ca-app-pub-3940256099942544/1033173712',
);
const _rewardedId = String.fromEnvironment('ADMOB_REWARDED', defaultValue: 'ca-app-pub-3940256099942544/5224354917');

abstract final class Ads {
  static InterstitialAd? _interstitial;
  static RewardedAd? _rewarded;
  static int _finished = 0;
  static bool _started = false;

  static bool get rewardedReady => _rewarded != null;

  static void init() {
    if (!Platform.isAndroid) return;
    // consentimento (LGPD/GDPR) antes de pedir qualquer anúncio
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => ConsentForm.loadAndShowConsentFormIfRequired((_) => _start()),
      (_) => _start(),
    );
  }

  static Future<void> _start() async {
    if (_started || !await ConsentInformation.instance.canRequestAds()) return;
    _started = true;
    await MobileAds.instance.updateRequestConfiguration(
      RequestConfiguration(maxAdContentRating: MaxAdContentRating.pg),
    );
    await MobileAds.instance.initialize();
    _loadInterstitial();
    _loadRewarded();
  }

  static void _loadInterstitial() => InterstitialAd.load(
    adUnitId: _interstitialId,
    request: const AdRequest(),
    adLoadCallback: InterstitialAdLoadCallback(onAdLoaded: (ad) => _interstitial = ad, onAdFailedToLoad: (_) {}),
  );

  static void _loadRewarded() => RewardedAd.load(
    adUnitId: _rewardedId,
    request: const AdRequest(),
    rewardedAdLoadCallback: RewardedAdLoadCallback(onAdLoaded: (ad) => _rewarded = ad, onAdFailedToLoad: (_) {}),
  );

  /// Entre uma fase e outra: a cada 3 partidas encerradas, nunca antes da fase 8.
  static void afterLevel(int level, void Function() next) {
    final ad = _interstitial;
    if (level > 0 && level < 8 || ++_finished % 3 != 0 || ad == null) return next();
    _interstitial = null;
    void done(InterstitialAd shown) {
      shown.dispose();
      _loadInterstitial();
      next();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: done,
      onAdFailedToShowFullScreenContent: (shown, _) => done(shown),
    );
    ad.show();
  }

  /// Anúncio que o jogador escolhe ver; [reward] só roda se assistiu até ganhar.
  static void showRewarded(void Function() reward) {
    final ad = _rewarded;
    if (ad == null) return;
    _rewarded = null;
    var earned = false;
    void done(RewardedAd shown) {
      shown.dispose();
      _loadRewarded();
      if (earned) reward();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: done,
      onAdFailedToShowFullScreenContent: (shown, _) => done(shown),
    );
    ad.show(onUserEarnedReward: (_, _) => earned = true);
  }
}
