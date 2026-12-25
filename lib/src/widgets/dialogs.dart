import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../meta.dart';
import '../models.dart';
import '../theme.dart';
import 'confetti.dart';

/// Google Play page of the game, used when sharing.
const storeLink = 'https://play.google.com/store/apps/details?id=com.teknolojix.kelime_rotalari';

/// Opens the phone's share sheet; falls back to copying when that fails.
Future<bool> shareText(String text) async {
  try {
    await SharePlus.instance.share(ShareParams(text: text));
    return true;
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: text));
    return false;
  }
}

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
          const GoldCoin(size: 24),
          const SizedBox(width: 6),
          Text('+$coins altın', style: const TextStyle(color: Palette.gold, fontSize: 18, fontWeight: FontWeight.w900)),
        ]),
      );

Future<T?> _show<T>(BuildContext context, Widget child, {bool confetti = false}) => showGeneralDialog<T>(
      context: context,
      barrierDismissible: false,
      barrierColor: const Color(0xaa000814),
      transitionDuration: const Duration(milliseconds: 380),
      pageBuilder: (_, _, _) => Stack(children: [
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
              child: Material(type: MaterialType.transparency, child: child),
            ),
          ),
        ),
        if (confetti) const Positioned.fill(child: Confetti()),
      ]),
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
    confetti: stars == 3,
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
      Builder(builder: (ctx) => _primary(coins > 0 ? 'Devam' : 'Kapat', () => Navigator.pop(ctx))),
    ]),
    confetti: coins > 0,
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
      SizedBox(
        width: double.infinity,
        height: 46,
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: Palette.gold,
            side: const BorderSide(color: Palette.gold, width: 1.6),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          ),
          onPressed: () => shareText('$share\n$storeLink'),
          icon: const Icon(Icons.share_rounded),
          label: const Text('Sonucu paylaş', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
      ),
      const SizedBox(height: 10),
      Builder(builder: (ctx) => _primary('Tamam', () => Navigator.pop(ctx))),
    ]),
    confetti: true,
  );
}

/// Shown when the player reaches a new player level.
Future<void> showLevelUp(BuildContext context, {required int level, required int coins}) {
  final newTitle = titleFor(level) != titleFor(level - 1);
  return _show(
    context,
    _frame(children: [
      Container(
        width: 96,
        height: 96,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(colors: [Color(0xffffefae), Color(0xffffad26)]),
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [BoxShadow(color: Color(0x99ffce66), blurRadius: 24)],
        ),
        child: Text('$level',
            style: const TextStyle(color: Palette.ink, fontSize: 44, fontWeight: FontWeight.w900)),
      ),
      const SizedBox(height: 12),
      const Text('Seviye atladın!', style: _title),
      const SizedBox(height: 6),
      Text(newTitle ? 'Yeni unvanın: ${titleFor(level)}' : 'Unvanın: ${titleFor(level)}',
          textAlign: TextAlign.center, style: _body),
      _reward(coins),
      const SizedBox(height: 16),
      Builder(builder: (ctx) => _primary('Harika!', () => Navigator.pop(ctx))),
    ]),
    confetti: true,
  );
}

/// "Which province is this stop in?"; [onAnswer] records it and returns the coins won.
Future<void> showQuiz(
  BuildContext context, {
  required Chapter chapter,
  required int index,
  required int Function(bool correct) onAnswer,
}) {
  final options = quizOptions(index, chapter.city, chapter.alsoIn);
  return _show(
    context,
    _QuizBody(chapter: chapter, options: options, onAnswer: onAnswer),
  );
}

class _QuizBody extends StatefulWidget {
  final Chapter chapter;
  final List<String> options;
  final int Function(bool correct) onAnswer;
  const _QuizBody({required this.chapter, required this.options, required this.onAnswer});

  @override
  State<_QuizBody> createState() => _QuizBodyState();
}

class _QuizBodyState extends State<_QuizBody> {
  String? picked;
  int won = 0;

  bool _right(String o) => o == widget.chapter.city || widget.chapter.alsoIn.contains(o);

  @override
  Widget build(BuildContext context) {
    final answered = picked != null;
    return Stack(children: [
      _frame(children: [
        const Icon(Icons.quiz_rounded, color: Palette.gold, size: 48),
        const SizedBox(height: 6),
        const Text('Biliyor muydun?', style: _title),
        const SizedBox(height: 8),
        Text('${widget.chapter.name} hangi ilimizde?', textAlign: TextAlign.center, style: _body),
        const SizedBox(height: 14),
        for (final o in widget.options)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: !answered
                      ? const Color(0xff1f5f99)
                      : _right(o)
                          ? Palette.green
                          : (o == picked ? Palette.red : const Color(0xff31577c)),
                  disabledBackgroundColor: _right(o)
                      ? Palette.green
                      : (o == picked ? Palette.red : const Color(0xff31577c)),
                  disabledForegroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                    side: const BorderSide(color: Palette.gold, width: 1.4),
                  ),
                ),
                onPressed: answered
                    ? null
                    : () => setState(() {
                          picked = o;
                          won = widget.onAnswer(_right(o));
                        }),
                child: Text(o, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              ),
            ),
          ),
        if (answered) ...[
          Text(_right(picked!) ? 'Doğru!' : 'Doğru cevap: ${widget.chapter.city}',
              style: _title.copyWith(fontSize: 20, color: _right(picked!) ? Palette.gold : Colors.white)),
          _reward(won),
          const SizedBox(height: 14),
          _primary('Devam', () => Navigator.pop(context)),
        ] else
          Text('Doğru cevap +$quizReward altın kazandırır.',
              style: _body.copyWith(color: Colors.white60, fontSize: 12)),
      ]),
      if (answered && _right(picked!)) const Positioned.fill(child: Confetti(pieces: 50)),
    ]);
  }
}

/// Offers an optional rewarded ad; true when the player wants to watch it.
Future<bool> offerAd(BuildContext context, {required String title, required String message}) async {
  final result = await _show<bool>(
    context,
    _frame(children: [
      Text(title, style: _title, textAlign: TextAlign.center),
      const SizedBox(height: 12),
      const Icon(Icons.ondemand_video_rounded, color: Palette.gold, size: 56),
      const SizedBox(height: 12),
      Text(message, style: _body, textAlign: TextAlign.center),
      const SizedBox(height: 18),
      Builder(builder: (ctx) => _primary('Reklam izle', () => Navigator.pop(ctx, true))),
      Builder(
        builder: (ctx) => TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Vazgeç', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w800)),
        ),
      ),
    ]),
  );
  return result ?? false;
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
