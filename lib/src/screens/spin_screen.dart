import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../meta.dart';
import '../theme.dart';
import '../widgets/confetti.dart';

/// The daily fortune wheel: one free spin a day.
class SpinScreen extends StatefulWidget {
  const SpinScreen({super.key});

  @override
  State<SpinScreen> createState() => _SpinScreenState();
}

class _SpinScreenState extends State<SpinScreen> with SingleTickerProviderStateMixin {
  late final controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200));
  late final curve = CurvedAnimation(parent: controller, curve: Curves.easeOutQuart);
  double from = 0, to = 0;
  int? prize;
  bool showResult = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> spin() async {
    final scope = AppScope.of(context);
    if (!scope.progress.canSpin || controller.isAnimating) return;
    scope.feedback.play('shuffle');
    final index = pickWheelPrize(math.Random());
    final slice = 2 * math.pi / wheelPrizes.length;
    // The pointer is at the top; turn the wheel so the prize's centre lands there.
    final target = -(index + .5) * slice;
    setState(() {
      prize = index;
      from = to % (2 * math.pi);
      to = target - 6 * 2 * math.pi;
      showResult = false;
    });
    await controller.forward(from: 0);
    if (!mounted) return;
    scope.progress.applySpin(index);
    scope.feedback.play('complete');
    setState(() => showResult = true);
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final can = scope.progress.canSpin;
    return Scaffold(
      backgroundColor: Palette.navy,
      appBar: AppBar(
        backgroundColor: Palette.navy,
        foregroundColor: Palette.gold,
        centerTitle: true,
        title: const Text('Şans Çarkı', style: TextStyle(fontWeight: FontWeight.w900, color: Palette.gold)),
      ),
      body: Stack(children: [
        LayoutBuilder(builder: (context, box) {
          final size = math.min(box.maxWidth - 40, box.maxHeight * .58).clamp(200.0, 420.0);
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(children: [
              const Text('Her gün bir kez bedava çevir!',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              Center(
                child: SizedBox(
                  width: size,
                  height: size + 18,
                  child: Stack(alignment: Alignment.topCenter, children: [
                    Positioned(
                      top: 18,
                      child: AnimatedBuilder(
                        animation: curve,
                        builder: (_, _) => Transform.rotate(
                          angle: from + (to - from) * curve.value,
                          child: SizedBox(width: size, height: size, child: CustomPaint(painter: _WheelPainter())),
                        ),
                      ),
                    ),
                    const SizedBox(width: 34, height: 40, child: CustomPaint(painter: _PointerPainter())),
                    Positioned(
                      top: 18 + size / 2 - 32,
                      child: Material(
                        color: can ? Palette.green : const Color(0xff31577c),
                        shape: const CircleBorder(side: BorderSide(color: Palette.gold, width: 3)),
                        elevation: 6,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: can ? spin : null,
                          child: const SizedBox(
                            width: 64,
                            height: 64,
                            child: Center(
                              child: Text('ÇEVİR',
                                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13)),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
              const SizedBox(height: 18),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: showResult && prize != null
                    ? Container(
                        key: const ValueKey('won'),
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                        decoration: royalBox(bright: true),
                        child: Text('Kazandın: ${wheelPrizes[prize!].label}!',
                            style: const TextStyle(color: Palette.ink, fontSize: 20, fontWeight: FontWeight.w900)),
                      )
                    : Text(
                        can ? 'Ortadaki düğmeye dokun.' : 'Bugünkü hakkını kullandın. Yarın yine gel!',
                        key: ValueKey(can),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700),
                      ),
              ),
              const SizedBox(height: 10),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 28),
                child: Text('İpucu ödülleri bir sonraki ipucunu bedava yapar; hangi ipucunu istersen kullanabilirsin.',
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, fontSize: 12)),
              ),
            ]),
          );
        }),
        if (showResult) const Positioned.fill(child: Confetti()),
      ]),
    );
  }
}

/// The gold arrow above the wheel that marks the prize.
class _PointerPainter extends CustomPainter {
  const _PointerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawShadow(path, Colors.black, 4, false);
    canvas.drawPath(path, Paint()..color = const Color(0xffffce66));
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeJoin = StrokeJoin.round
          ..color = Colors.white);
  }

  @override
  bool shouldRepaint(_PointerPainter old) => false;
}

class _WheelPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    final slice = 2 * math.pi / wheelPrizes.length;
    final rect = Rect.fromCircle(center: center, radius: radius);
    for (var i = 0; i < wheelPrizes.length; i++) {
      // Slice i spans from the top (-90°) clockwise.
      final start = -math.pi / 2 + i * slice;
      canvas.drawArc(rect, start, slice, true, Paint()..color = wheelPrizes[i].color);
      canvas.drawArc(rect, start, slice, true,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = const Color(0xffffce66));
      final mid = start + slice / 2;
      final painter = TextPainter(
        text: TextSpan(
          text: wheelPrizes[i].label,
          style: TextStyle(color: Colors.white, fontSize: radius * .11, fontWeight: FontWeight.w900),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(mid);
      canvas.translate(radius * .62, 0);
      canvas.rotate(math.pi / 2);
      painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
      canvas.restore();
    }
    canvas.drawCircle(center, radius, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..color = const Color(0xffffce66));
    for (var i = 0; i < wheelPrizes.length * 2; i++) {
      final a = i * slice / 2;
      canvas.drawCircle(center + Offset(math.cos(a), math.sin(a)) * (radius - 3), 3.2, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_WheelPainter old) => false;
}
