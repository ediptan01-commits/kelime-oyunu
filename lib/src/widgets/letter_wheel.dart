import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../board_theme.dart';
import '../theme.dart';

/// Circular letter wheel: drag across letters, or tap them one by one.
///
/// Dragging submits the word when the finger lifts. In tap mode, tapping the
/// last letter again removes it and the centre button submits.
class LetterWheel extends StatefulWidget {
  final List<String> letters;
  final double size;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmit;
  final VoidCallback onLetter;
  final BoardTheme theme;

  const LetterWheel({
    super.key,
    required this.letters,
    required this.size,
    required this.onChanged,
    required this.onSubmit,
    required this.onLetter,
    this.theme = classicTheme,
  });

  @override
  State<LetterWheel> createState() => _LetterWheelState();
}

class _LetterWheelState extends State<LetterWheel> {
  final picked = <int>[];
  Offset? finger;
  bool dragging = false, moved = false;

  int get count => widget.letters.length;
  double get radius => widget.size * (count <= 4 ? .31 : .34);
  double get tile => math.min(widget.size * (count <= 5 ? .25 : .21), 64);

  Offset centerOf(int i) {
    final a = -math.pi / 2 + 2 * math.pi * i / count;
    final mid = widget.size / 2;
    return Offset(mid + math.cos(a) * radius, mid + math.sin(a) * radius);
  }

  int? hit(Offset p, {double slack = .62}) {
    int? best;
    var bestDistance = double.infinity;
    for (var i = 0; i < count; i++) {
      final d = (centerOf(i) - p).distance;
      if (d < tile * slack && d < bestDistance) {
        best = i;
        bestDistance = d;
      }
    }
    return best;
  }

  @override
  void didUpdateWidget(LetterWheel old) {
    super.didUpdateWidget(old);
    if (old.letters.join() != widget.letters.join() && picked.isNotEmpty) {
      picked.clear();
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.onChanged(''));
    }
  }

  String get word => picked.map((i) => widget.letters[i]).join();

  void add(int i) {
    setState(() => picked.add(i));
    widget.onLetter();
    widget.onChanged(word);
  }

  void removeLast() {
    setState(() => picked.removeLast());
    widget.onChanged(word);
  }

  void submit() {
    final w = word;
    setState(() {
      picked.clear();
      finger = null;
    });
    widget.onChanged('');
    if (w.isNotEmpty) widget.onSubmit(w);
  }

  void down(Offset p) {
    final i = hit(p);
    final mid = Offset(widget.size / 2, widget.size / 2);
    if (i == null) {
      if ((p - mid).distance < tile * .6 && picked.isNotEmpty) submit();
      return;
    }
    dragging = true;
    moved = false;
    finger = p;
    if (picked.isNotEmpty && picked.last == i) {
      removeLast(); // tap the last letter again to undo it
      dragging = false;
      return;
    }
    if (!picked.contains(i)) add(i);
  }

  void move(Offset p) {
    if (!dragging) return;
    setState(() => finger = p);
    final i = hit(p, slack: .5);
    if (i == null) return;
    if (!picked.contains(i)) {
      moved = true;
      add(i);
    } else if (picked.length >= 2 && picked[picked.length - 2] == i) {
      moved = true;
      removeLast(); // slide back to undo, as players expect
    }
  }

  void up() {
    if (!dragging) return;
    dragging = false;
    if (moved && picked.length >= 2) {
      submit();
    } else {
      setState(() => finger = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final points = [for (final i in picked) centerOf(i)];
    return SizedBox(
      width: size,
      height: size,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) => down(e.localPosition),
        onPointerMove: (e) => move(e.localPosition),
        onPointerUp: (_) => up(),
        onPointerCancel: (_) => up(),
        child: Stack(children: [
          Positioned.fill(
            child: Container(
              margin: EdgeInsets.all(size * .02),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  Palette.navyDeep.withValues(alpha: .25),
                  Palette.navyDeep.withValues(alpha: .62),
                ]),
                border: Border.all(color: Palette.gold, width: 2.4),
                boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 14)],
              ),
            ),
          ),
          Positioned.fill(
            child: CustomPaint(painter: _LinePainter(points, dragging ? finger : null, tile * .22, widget.theme.line)),
          ),
          Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: picked.isNotEmpty && !dragging
                  ? Container(
                      key: const ValueKey('ok'),
                      width: tile * .9,
                      height: tile * .9,
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: Palette.green),
                      child: Icon(Icons.check_rounded, color: Colors.white, size: tile * .55),
                    )
                  : Icon(Icons.auto_awesome, key: const ValueKey('star'), color: Palette.gold, size: tile * .4),
            ),
          ),
          for (var i = 0; i < count; i++)
            Positioned(
              left: centerOf(i).dx - tile / 2,
              top: centerOf(i).dy - tile / 2,
              child: AnimatedScale(
                scale: picked.contains(i) ? 1.12 : 1,
                duration: const Duration(milliseconds: 120),
                child: Container(
                  width: tile,
                  height: tile,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: picked.contains(i)
                          ? [widget.theme.pickedTop, widget.theme.pickedBottom]
                          : [widget.theme.wheelTop, widget.theme.wheelBottom],
                    ),
                    border: Border.all(color: widget.theme.border, width: 2),
                    boxShadow: const [BoxShadow(color: Color(0x66000000), offset: Offset(0, 3), blurRadius: 4)],
                  ),
                  child: Text(widget.letters[i],
                      style: TextStyle(fontSize: tile * .5, fontWeight: FontWeight.w900, color: widget.theme.letter)),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  final List<Offset> points;
  final Offset? finger;
  final double width;
  final Color color;
  const _LinePainter(this.points, this.finger, this.width, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    if (finger != null) path.lineTo(finger!.dx, finger!.dy);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_LinePainter old) => true;
}
