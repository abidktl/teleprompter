import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdService {
  static final AdService _instance = AdService._internal();
  factory AdService() => _instance;
  AdService._internal();

  RewardedAd? _rewardedAd;
  bool _isAdLoaded = false;

  // Test ID for Rewarded Ad (Android)
  final String _rewardedAdUnitId = 'ca-app-pub-3940256099942544/5224354917';

  Future<void> init() async {
    if (kIsWeb) return;
    await MobileAds.instance.initialize();
    _loadRewardedAd();
  }

  void _loadRewardedAd() {
    RewardedAd.load(
      adUnitId: _rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _isAdLoaded = true;
          debugPrint('Rewarded Ad Loaded');
        },
        onAdFailedToLoad: (error) {
          debugPrint('Rewarded Ad Failed to Load: $error');
          _isAdLoaded = false;
        },
      ),
    );
  }

  Future<bool> showRewardedAd({required VoidCallback onRewardEarned}) async {
    if (!_isAdLoaded || _rewardedAd == null) {
      _loadRewardedAd(); // Try loading again for next time
      return false;
    }

    bool earned = false;
    _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _loadRewardedAd();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _loadRewardedAd();
      },
    );

    await _rewardedAd!.show(onUserEarnedReward: (ad, reward) {
      earned = true;
      onRewardEarned();
    });

    return earned;
  }

  bool get isReady => _isAdLoaded;
}
