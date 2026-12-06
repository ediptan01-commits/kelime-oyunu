import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Colours and shared decorations of the navy-and-gold look.
abstract final class Palette {
  static const navy = Color(0xff071c36);
  static const navyLight = Color(0xff114a78);
  static const navyDeep = Color(0xff02152a);
  static const gold = Color(0xffffce66);
  static const goldDeep = Color(0xffe8a53a);
  static const ivory = Color(0xfffff8e6);
  static const ink = Color(0xff0a2a4d);
  static const green = Color(0xff16b04a);
  static const red = Color(0xffe0483e);
  static const blue = Color(0xff3aa0ff);
}

BoxDecoration royalBox({double radius = 20, bool bright = false}) => BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: bright
            ? const [Color(0xffffefae), Color(0xffffad26)]
            : const [Color(0xee114a78), Color(0xee092b53), Color(0xee02152a)],
      ),
      border: Border.all(color: Palette.gold, width: 1.6),
      borderRadius: BorderRadius.circular(radius),
      boxShadow: const [BoxShadow(color: Color(0x9901162e), blurRadius: 12, offset: Offset(0, 6))],
    );

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: Palette.navyLight, primary: Palette.navyLight),
  );
  return base.copyWith(
    scaffoldBackgroundColor: Palette.navy,
    dialogTheme: const DialogThemeData(backgroundColor: Palette.ivory),
  );
}

/// A full-screen photo with a soft navy gradient so text stays readable.
class PhotoBackground extends StatelessWidget {
  final String photo;
  final double darken;
  final Widget child;
  const PhotoBackground({super.key, required this.photo, this.darken = .35, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xff02172f), Color(0xff104779), Color(0xff03162f)],
          ),
        ),
      ),
      Image.asset(photo, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox.shrink()),
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Palette.navyDeep.withValues(alpha: darken * .9),
              Palette.navyDeep.withValues(alpha: darken * .4),
              Palette.navyDeep.withValues(alpha: darken + .3),
            ],
            stops: const [0, .45, 1],
          ),
        ),
      ),
      child,
    ]);
  }
}

/// A drawn gold coin with a rim and a shine; no currency sign.
class GoldCoin extends StatelessWidget {
  final double size;
  const GoldCoin({super.key, this.size = 20});

  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: CustomPaint(painter: _CoinPainter()));
}

class _CoinPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas.drawCircle(c, r, Paint()..color = const Color(0xffb8770f));
    canvas.drawCircle(
        c,
        r * .86,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-.35, -.4),
            colors: [Color(0xfffff3b0), Color(0xffffcf3f), Color(0xffe39a12)],
            stops: [0, .55, 1],
          ).createShader(Rect.fromCircle(center: c, radius: r)));
    canvas.drawCircle(
        c,
        r * .6,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .12
          ..color = const Color(0x99b8770f));
    // A small star in the middle, like the stamp on an old coin.
    final star = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final d = (i.isEven ? .36 : .16) * r;
      final p = c + Offset(math.cos(a), math.sin(a)) * d;
      i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(star..close(), Paint()..color = const Color(0xffb8770f));
    canvas.drawArc(Rect.fromCircle(center: c, radius: r * .72), math.pi * 1.1, math.pi * .45, false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .1
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xccffffff));
  }

  @override
  bool shouldRepaint(_CoinPainter old) => false;
}

/// Coin counter chip.
class CoinChip extends StatelessWidget {
  final int coins;
  const CoinChip(this.coins, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: royalBox(radius: 18),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const GoldCoin(size: 20),
        const SizedBox(width: 6),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
          child: Text('$coins',
              key: ValueKey(coins),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
        ),
      ]),
    );
  }
}

/// Round icon button with a gold rim used across screens.
class RoundButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String? badge;
  final String tooltip;
  final double size;
  final bool active;
  final Color? badgeColor;
  const RoundButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.badge,
    this.size = 52,
    this.active = false,
    this.badgeColor,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Stack(clipBehavior: Clip.none, children: [
        Material(
          color: active ? Palette.gold : const Color(0xe6072f58),
          shape: const CircleBorder(side: BorderSide(color: Palette.gold, width: 2)),
          elevation: 4,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(icon, color: active ? Palette.ink : Palette.gold, size: size * .5),
            ),
          ),
        ),
        if (badge != null)
          Positioned(
            right: -6,
            bottom: -6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: badgeColor ?? Palette.ivory,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Palette.goldDeep),
              ),
              child: Text(badge!,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Palette.ink)),
            ),
          ),
      ]),
    );
  }
}

/// Row of up to three stars.
class StarRow extends StatelessWidget {
  final int stars;
  final double size;
  const StarRow(this.stars, {super.key, this.size = 14});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 0; i < 3; i++)
        Icon(i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
            size: size, color: i < stars ? Palette.gold : Colors.white38),
    ]);
  }
}
