import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A one-shot burst of confetti that falls over its child area.
class Confetti extends StatefulWidget {
  final int pieces;
  final Duration duration;
  const Confetti({super.key, this.pieces = 90, this.duration = const Duration(milliseconds: 2600)});

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _Piece {
  final double x, speed, drift, spin, size, delay;
  final Color color;
  const _Piece(this.x, this.speed, this.drift, this.spin, this.size, this.delay, this.color);
}

const _colors = [
  Color(0xffffce66),
  Color(0xffe0483e),
  Color(0xff3aa0ff),
  Color(0xff16b04a),
  Color(0xffff8fb5),
  Color(0xffffffff),
];

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final controller = AnimationController(vsync: this, duration: widget.duration)..forward();
  late final List<_Piece> pieces;

  @override
  void initState() {
    super.initState();
    final r = math.Random();
    pieces = [
      for (var i = 0; i < widget.pieces; i++)
        _Piece(
          r.nextDouble(),
          .7 + r.nextDouble() * .6,
          (r.nextDouble() - .5) * .25,
          (r.nextDouble() - .5) * 14,
          6 + r.nextDouble() * 7,
          r.nextDouble() * .25,
          _colors[i % _colors.length],
        ),
    ];
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: controller,
        builder: (_, _) => CustomPaint(size: Size.infinite, painter: _ConfettiPainter(pieces, controller.value)),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final List<_Piece> pieces;
  final double t;
  _ConfettiPainter(this.pieces, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    if (t >= 1) return;
    final paint = Paint();
    for (final p in pieces) {
      final local = ((t - p.delay) / (1 - p.delay)).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final y = -20 + local * p.speed * (size.height + 40);
      final x = (p.x + p.drift * local + math.sin(local * 9 + p.x * 20) * .02) * size.width;
      final fade = local > .8 ? (1 - local) / .2 : 1.0;
      paint.color = p.color.withValues(alpha: fade);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.spin * local);
      canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * .55), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
