import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models.dart';
import '../theme.dart';

Widget _frame({required List<Widget> children}) => Container(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
      decoration: royalBox(radius: 28),
      child: Column(mainAxisSize: MainAxisSize.min, children: children),
    );

const _title = TextStyle(color: Palette.gold, fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: .5);
const _body = TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600, height: 1.35);

Widget _primary(String label, VoidCallback onTap) => SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: Palette.green,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
            side: const BorderSide(color: Palette.gold, width: 2),
          ),
        ),
        onPressed: onTap,
        child: Text(label, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
      ),
    );

Widget _reward(int coins) => coins <= 0
    ? const SizedBox.shrink()
    : Container(
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0x33ffce66),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Palette.gold),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.monetization_on, color: Palette.gold),
          const SizedBox(width: 6),
          Text('+$coins altın', style: const TextStyle(color: Palette.gold, fontSize: 18, fontWeight: FontWeight.w900)),
        ]),
      );

Future<T?> _show<T>(BuildContext context, Widget child) => showGeneralDialog<T>(
      context: context,
      barrierDismissible: false,
      barrierColor: const Color(0xaa000814),
      transitionDuration: const Duration(milliseconds: 380),
      pageBuilder: (_, _, _) => SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Material(type: MaterialType.transparency, child: child),
          ),
        ),
      ),
      transitionBuilder: (_, a, _, child) => ScaleTransition(
        scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack),
        child: FadeTransition(opacity: a, child: child),
      ),
    );

/// Stars that appear one after another.
class _AnimatedStars extends StatelessWidget {
  final int stars;
  const _AnimatedStars(this.stars);

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      for (var i = 0; i < 3; i++)
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 450 + i * 250),
          curve: Interval(i * .25, 1, curve: Curves.elasticOut),
          builder: (_, t, _) => Transform.scale(
            scale: i < stars ? t : 1,
            child: Padding(
              padding: EdgeInsets.only(bottom: i == 1 ? 14 : 0, left: 4, right: 4),
              child: Icon(
                i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                size: i == 1 ? 68 : 54,
                color: i < stars ? Palette.gold : Colors.white30,
                shadows: const [Shadow(color: Color(0x99000000), blurRadius: 8)],
              ),
            ),
          ),
        ),
    ]);
  }
}

const _praise = ['İyi iş!', 'Harika!', 'Mükemmel!'];

Future<void> showLevelComplete(
  BuildContext context, {
  required int level,
  required int stars,
  required int coins,
  required int words,
  required int bonus,
  required bool hasNext,
}) {
  return _show(
    context,
    _frame(children: [
      _AnimatedStars(stars),
      const SizedBox(height: 8),
      Text(_praise[(stars - 1).clamp(0, 2)], style: _title),
      const SizedBox(height: 6),
      Text('Bölüm ${level + 1} tamamlandı', style: _body),
      const SizedBox(height: 4),
      Text('$words kelime${bonus > 0 ? ' · $bonus bonus' : ''}',
          style: _body.copyWith(color: Colors.white70, fontSize: 14)),
      if (stars < 3)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text('İpucu kullanmadan bitirirsen 3 yıldız kazanırsın.',
              textAlign: TextAlign.center, style: _body.copyWith(color: Colors.white60, fontSize: 12)),
        ),
      _reward(coins),
      const SizedBox(height: 18),
      Builder(builder: (ctx) => _primary(hasNext ? 'Devam et' : 'Ana sayfa', () => Navigator.pop(ctx))),
    ]),
  );
}

Future<void> showPostcard(BuildContext context, Chapter chapter, int index, {int coins = 0}) {
  return _show(
    context,
    _frame(children: [
      Text(coins > 0 ? 'Yeni kartpostal!' : 'Kartpostal ${index + 1}', style: _title.copyWith(fontSize: 22)),
      const SizedBox(height: 12),
      Transform.rotate(
        angle: -.025,
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
          decoration: BoxDecoration(
            color: Palette.ivory,
            borderRadius: BorderRadius.circular(6),
            boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 12, offset: Offset(0, 6))],
          ),
          child: Column(children: [
            AspectRatio(
              aspectRatio: 4 / 3,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: Image.asset(chapter.photo,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const ColoredBox(
                        color: Palette.navyLight, child: Icon(Icons.photo, color: Palette.gold, size: 48))),
              ),
            ),
            const SizedBox(height: 8),
            Text(chapter.name,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Palette.ink, fontSize: 19, fontWeight: FontWeight.w900)),
          ]),
        ),
      ),
      const SizedBox(height: 14),
      Text(chapter.fact, textAlign: TextAlign.center, style: _body.copyWith(fontSize: 14)),
      _reward(coins),
      const SizedBox(height: 16),
      Builder(builder: (ctx) => _primary('Kapat', () => Navigator.pop(ctx))),
    ]),
  );
}

Future<void> showDailyComplete(
  BuildContext context, {
  required int number,
  required int words,
  required int bonus,
  required int hints,
  required int streak,
  required int coins,
}) {
  final share = 'Kelime Bul · Günlük #$number\n'
      '✅ $words/$words kelime${bonus > 0 ? ' · 💎 $bonus bonus' : ''}\n'
      '${hints == 0 ? '⭐ İpucusuz' : '💡 $hints ipucu'} · 🔥 $streak gün seri';
  return _show(
    context,
    _frame(children: [
      const Icon(Icons.local_fire_department_rounded, color: Color(0xffff9f1c), size: 64),
      Text('$streak gün seri!', style: _title),
      const SizedBox(height: 6),
      Text('Günlük bulmaca #$number tamamlandı.\nYarın yeni bir bulmaca seni bekliyor.',
          textAlign: TextAlign.center, style: _body),
      _reward(coins),
      const SizedBox(height: 16),
      StatefulBuilder(builder: (ctx, setState) {
        var copied = false;
        return StatefulBuilder(
          builder: (ctx, update) => SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Palette.gold,
                side: const BorderSide(color: Palette.gold, width: 1.6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              ),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: share));
                update(() => copied = true);
              },
              icon: Icon(copied ? Icons.check_rounded : Icons.copy_rounded),
              label: Text(copied ? 'Kopyalandı, paylaşabilirsin' : 'Sonucu kopyala',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        );
      }),
      const SizedBox(height: 10),
      Builder(builder: (ctx) => _primary('Tamam', () => Navigator.pop(ctx))),
    ]),
  );
}

Future<bool> confirm(BuildContext context, String title, String message, String action) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Palette.red),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return result ?? false;
}
