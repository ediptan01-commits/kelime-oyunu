import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../board_theme.dart';
import '../progress.dart';
import '../theme.dart';
import '../widgets/ad_banner.dart';

/// Board themes the player can buy with in-game gold.
class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([scope.progress, scope.ads]),
      builder: (context, _) {
        final p = scope.progress;
        return Scaffold(
          bottomNavigationBar: const AdBanner(),
          backgroundColor: Palette.navy,
          appBar: AppBar(
            backgroundColor: Palette.navy,
            foregroundColor: Palette.gold,
            centerTitle: true,
            title: const Text('Mağaza', style: TextStyle(fontWeight: FontWeight.w900, color: Palette.gold)),
            actions: [Padding(padding: const EdgeInsets.only(right: 12), child: CoinChip(p.coins))],
          ),
          body: ListView(padding: const EdgeInsets.all(16), children: [
            if (scope.ads.canShowBanners) ...[
              _FreeGoldCard(
                left: p.adsLeft,
                ready: scope.ads.ready,
                onWatch: () async {
                  if (await scope.ads.show()) {
                    p.rewardAdCoins();
                    scope.feedback.play('complete');
                  }
                },
              ),
              const SizedBox(height: 20),
            ],
            const Text('Harf temaları',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            const Text('Bulmaca kutularının ve harf çarkının görünümünü değiştir. Bir kez al, istediğin zaman kullan.',
                style: TextStyle(color: Colors.white60, fontSize: 12.5)),
            const SizedBox(height: 12),
            for (final t in boardThemes)
              _ThemeCard(
                theme: t,
                owned: p.ownedThemes.contains(t.id),
                selected: p.themeId == t.id,
                onTap: () {
                  final owned = p.ownedThemes.contains(t.id);
                  if (!owned && p.coins < t.price) {
                    scope.feedback.error();
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text('${t.name} için ${t.price - p.coins} altın daha gerekiyor.'),
                    ));
                    return;
                  }
                  p.useTheme(t);
                  scope.feedback.play(owned ? 'button' : 'complete');
                },
              ),
          ]),
        );
      },
    );
  }
}

class _ThemeCard extends StatelessWidget {
  final BoardTheme theme;
  final bool owned, selected;
  final VoidCallback onTap;
  const _ThemeCard({required this.theme, required this.owned, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Ink(
            padding: const EdgeInsets.all(12),
            decoration: royalBox(radius: 18),
            child: Row(children: [
              // A small preview: two board tiles and a wheel letter.
              for (final (l, shown) in const [('K', true), ('', false)])
                Container(
                  width: 36,
                  height: 36,
                  margin: const EdgeInsets.only(right: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    color: shown ? null : theme.empty,
                    gradient: shown
                        ? LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [theme.tileTop, theme.tileBottom])
                        : null,
                    border: Border.all(color: theme.border, width: 1.4),
                  ),
                  child: Text(l, style: TextStyle(color: theme.letter, fontWeight: FontWeight.w900, fontSize: 19)),
                ),
              const SizedBox(width: 6),
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [theme.pickedTop, theme.pickedBottom]),
                  border: Border.all(color: theme.border, width: 2),
                ),
                child: Text('L', style: TextStyle(color: theme.letter, fontWeight: FontWeight.w900, fontSize: 19)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(theme.name,
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900)),
              ),
              if (selected)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.check_circle_rounded, color: Palette.green, size: 26),
                    Text('Seçili', style: TextStyle(color: Palette.green, fontWeight: FontWeight.w900, fontSize: 12)),
                  ]),
                )
              else
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: owned ? const Color(0xff1f5f99) : Palette.goldDeep,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: onTap,
                  child: Text(owned ? 'Kullan' : '${theme.price} altın',
                      style: const TextStyle(fontWeight: FontWeight.w900)),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Watch an optional ad for gold, a few times a day.
class _FreeGoldCard extends StatelessWidget {
  final int left;
  final bool ready;
  final VoidCallback onWatch;
  const _FreeGoldCard({required this.left, required this.ready, required this.onWatch});

  @override
  Widget build(BuildContext context) {
    final canWatch = ready && left > 0;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: royalBox(radius: 18),
      child: Row(children: [
        const GoldCoin(size: 44),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Bedava altın',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900)),
            const SizedBox(height: 2),
            Text(
              left <= 0
                  ? 'Bugünlük bitti, yarın yine gel.'
                  : 'Kısa bir reklam izle, ${Economy.adCoins} altın kazan. Bugün kalan: $left',
              style: const TextStyle(color: Colors.white70, fontSize: 12.5),
            ),
          ]),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: Palette.green,
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          onPressed: canWatch ? onWatch : null,
          icon: const Icon(Icons.ondemand_video_rounded, size: 18),
          label: Text(ready || left <= 0 ? 'İzle' : 'Hazırlanıyor',
              style: const TextStyle(fontWeight: FontWeight.w900)),
        ),
      ]),
    );
  }
}
