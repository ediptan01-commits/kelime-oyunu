import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// AdMob identifiers. The units below are Google's public test units;
/// replace them with the real units from AdMob before a release. The app id
/// lives in scripts/configure_android.py (AndroidManifest meta-data).
abstract final class AdIds {
  static const rewardedAndroid = 'ca-app-pub-3940256099942544/5224354917';
  static const bannerAndroid = 'ca-app-pub-3940256099942544/9214589741';
}

/// The game's ads: optional rewarded videos the player chooses to watch, and
/// a banner under the menu screens (never on the puzzle itself).
abstract class Ads extends ChangeNotifier {
  /// True once consent allows ad requests, so banners may load.
  bool get canShowBanners;

  /// True when an ad has loaded and can be shown right away.
  bool get ready;

  /// True when the player must be able to reopen the privacy choices (EEA/UK).
  bool get privacyOptionsRequired;

  /// Asks for consent where the law requires it, then loads the first ad.
  Future<void> start();

  /// Shows the loaded ad; completes with true when the reward was earned.
  Future<bool> show();

  /// Reopens the consent form so the player can change their choice.
  Future<void> showPrivacyOptions();
}

/// Used in tests, on the web and on desktop: never has an ad.
class NoAds extends Ads {
  @override
  bool get canShowBanners => false;
  @override
  bool get ready => false;
  @override
  bool get privacyOptionsRequired => false;
  @override
  Future<void> start() async {}
  @override
  Future<bool> show() async => false;
  @override
  Future<void> showPrivacyOptions() async {}
}

/// Google AdMob with the User Messaging Platform consent form.
class AdMobAds extends Ads {
  RewardedAd? _ad;
  bool _loading = false;
  bool _canRequest = false;
  bool _privacyRequired = false;
  int _failures = 0;

  /// AdMob on Android phones; [NoAds] everywhere else.
  static Ads forPlatform() => !kIsWeb && Platform.isAndroid ? AdMobAds() : NoAds();

  @override
  bool get canShowBanners => _canRequest;

  @override
  bool get ready => _ad != null;
  @override
  bool get privacyOptionsRequired => _privacyRequired;

  @override
  Future<void> start() async {
    try {
      final updated = Completer<void>();
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () => updated.complete(),
        (_) => updated.complete(), // offline: use the choice saved last time
      );
      await updated.future;
      final dismissed = Completer<void>();
      await ConsentForm.loadAndShowConsentFormIfRequired((_) => dismissed.complete());
      await dismissed.future;
      await _refreshConsent();
    } catch (e) {
      debugPrint('ads: consent failed: $e');
    }
  }

  Future<void> _refreshConsent() async {
    _privacyRequired = await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() ==
        PrivacyOptionsRequirementStatus.required;
    final could = _canRequest;
    _canRequest = await ConsentInformation.instance.canRequestAds();
    if (_canRequest && !could) {
      await MobileAds.instance.initialize();
      await MobileAds.instance.updateRequestConfiguration(
        // The game is for everyone 13+, so keep ad content family friendly.
        RequestConfiguration(maxAdContentRating: MaxAdContentRating.pg),
      );
    }
    notifyListeners();
    _load();
  }

  void _load() {
    if (!_canRequest || _loading || _ad != null) return;
    _loading = true;
    RewardedAd.load(
      adUnitId: AdIds.rewardedAndroid,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _loading = false;
          _failures = 0;
          _ad = ad;
          notifyListeners();
        },
        onAdFailedToLoad: (error) {
          _loading = false;
          _failures++;
          debugPrint('ads: load failed: ${error.message}');
          // Retry later, waiting longer after each failure (max ~5 minutes).
          final wait = Duration(seconds: (15 * _failures * _failures).clamp(15, 300));
          Timer(wait, _load);
        },
      ),
    );
  }

  @override
  Future<bool> show() async {
    final ad = _ad;
    if (ad == null) {
      _load();
      return false;
    }
    _ad = null;
    notifyListeners();
    var earned = false;
    final closed = Completer<bool>();
    ad.fullScreenContentCallback = FullScreenContentCallback<RewardedAd>(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        if (!closed.isCompleted) closed.complete(earned);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        if (!closed.isCompleted) closed.complete(false);
      },
    );
    await ad.show(onUserEarnedReward: (_, _) => earned = true);
    final result = await closed.future;
    _load();
    return result;
  }

  @override
  Future<void> showPrivacyOptions() async {
    final dismissed = Completer<void>();
    await ConsentForm.showPrivacyOptionsForm((_) => dismissed.complete());
    await dismissed.future;
    await _refreshConsent();
  }
}
