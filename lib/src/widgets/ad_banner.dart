import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import '../ads.dart';
import '../app_scope.dart';
import '../theme.dart';

/// An adaptive AdMob banner for the bottom of a menu screen. Takes no space
/// until an ad has loaded, so screens look the same without ads.
class AdBanner extends StatefulWidget {
  const AdBanner({super.key});

  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> {
  Ads? _ads;
  BannerAd? _banner;
  bool _loaded = false, _requested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ads = AppScope.of(context).ads;
    if (!identical(ads, _ads)) {
      _ads?.removeListener(_maybeLoad);
      _ads = ads..addListener(_maybeLoad);
    }
    _maybeLoad();
  }

  Future<void> _maybeLoad() async {
    if (_requested || !(_ads?.canShowBanners ?? false) || !mounted) return;
    _requested = true;
    final width = MediaQuery.sizeOf(context).width.truncate();
    AdSize? size;
    try {
      size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);
    } catch (e) {
      debugPrint('ads: no banner size: $e');
    }
    if (size == null || !mounted) return;
    _banner = BannerAd(
      adUnitId: AdIds.bannerAndroid,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          _banner = null;
          debugPrint('ads: banner failed: ${error.message}');
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _ads?.removeListener(_maybeLoad);
    _banner?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final banner = _banner;
    if (!_loaded || banner == null) return const SizedBox.shrink();
    return ColoredBox(
      color: Palette.navy,
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: SizedBox(
            width: banner.size.width.toDouble(),
            height: banner.size.height.toDouble(),
            child: AdWidget(ad: banner),
          ),
        ),
      ),
    );
  }
}
