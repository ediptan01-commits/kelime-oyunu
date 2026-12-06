import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../theme.dart';
import 'home_screen.dart';

/// Three short pages shown on the very first start.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final pages = PageController();
  int page = 0;

  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }

  void finish() {
    final scope = AppScope.of(context);
    scope.feedback.play('button');
    scope.progress.introSeen = true;
    scope.progress.save();
    Navigator.of(context).pushReplacement(PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (_, _, _) => const HomeScreen(),
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
    ));
  }

  void next() {
    if (page == 2) return finish();
    AppScope.of(context).feedback.play('button');
    pages.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final content = AppScope.of(context).content;
    return Scaffold(
      body: PhotoBackground(
        photo: content.chapters.first.photo,
        darken: .6,
        child: SafeArea(
          child: Column(children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: finish,
                child: const Text('Atla', style: TextStyle(color: Palette.gold, fontWeight: FontWeight.w800)),
              ),
            ),
            Expanded(
              child: PageView(
                controller: pages,
                onPageChanged: (i) => setState(() => page = i),
                children: const [
                  _Page(
                    title: 'Harfleri birleştir',
                    text: 'Parmağını çarktaki harflerin üzerinde gezdir, kelimeyi oluştur ve parmağını kaldır. '
                        'Bulduğun kelime bulmacaya yerleşir.',
                    child: _WheelDemo(),
                  ),
                  _Page(
                    title: 'Altın kazan, ipucu kullan',
                    text: 'Bulmacada olmayan kelimeler bonus sayılır ve altın kazandırır. Hızlı bulduğun kelimeler kombo yapar. '
                        'Takılırsan ipuçlarıyla harf, kutu ya da bütün bir kelime açabilirsin.',
                    child: _Icons(),
                  ),
                  _Page(
                    title: 'Türkiye\'yi gez',
                    text: '50 güzel durakta 800 bölüm seni bekliyor. Her durağı bitirince kartpostalını kazan, '
                        'haritada rotanı izle. Her gün yeni bir bulmaca, görevler ve şans çarkı var!',
                    child: Icon(Icons.travel_explore_rounded, color: Palette.gold, size: 120),
                  ),
                ],
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < 3; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: i == page ? 26 : 10,
                  height: 10,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: i == page ? Palette.gold : Colors.white30,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(40, 18, 40, 24),
              child: SizedBox(
                width: double.infinity,
                height: 58,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Palette.green,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(29),
                      side: const BorderSide(color: Palette.gold, width: 2.5),
                    ),
                  ),
                  onPressed: next,
                  child: Text(page == 2 ? 'Hadi başlayalım!' : 'İleri',
                      style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Page extends StatelessWidget {
  final String title, text;
  final Widget child;
  const _Page({required this.title, required this.text, required this.child});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            SizedBox(height: math.min(240, box.maxHeight * .45), child: Center(child: child)),
            const SizedBox(height: 18),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Palette.gold,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    shadows: [Shadow(color: Colors.black, blurRadius: 8)])),
            const SizedBox(height: 10),
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600, height: 1.4)),
          ]),
        ),
      ),
    );
  }
}

class _Icons extends StatelessWidget {
  const _Icons();

  @override
  Widget build(BuildContext context) {
    Widget bubble(IconData icon, Color color, String label) => Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xe6072f58),
              border: Border.all(color: Palette.gold, width: 2),
            ),
            child: Icon(icon, color: color, size: 36),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
        ]);
    return Wrap(alignment: WrapAlignment.center, spacing: 18, runSpacing: 14, children: [
      bubble(Icons.diamond_rounded, const Color(0xff8fd0ff), 'Bonus'),
      const Column(mainAxisSize: MainAxisSize.min, children: [SizedBox(width: 70, height: 70, child: Center(child: GoldCoin(size: 54))), SizedBox(height: 6), Text('Altın', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800))]),
      bubble(Icons.bolt_rounded, const Color(0xffff9f1c), 'Kombo'),
      bubble(Icons.lightbulb_rounded, Palette.gold, 'İpucu'),
    ]);
  }
}

/// A finger that spells K-A-L-E on a small wheel, over and over.
class _WheelDemo extends StatefulWidget {
  const _WheelDemo();

  @override
  State<_WheelDemo> createState() => _WheelDemoState();
}

class _WheelDemoState extends State<_WheelDemo> with SingleTickerProviderStateMixin {
  late final controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..repeat();
  static const letters = ['K', 'E', 'L', 'A'];
  static const path = [0, 3, 2, 1]; // K, A, L, E

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const size = 200.0;
    Offset at(int i) {
      final a = -math.pi / 2 + 2 * math.pi * i / letters.length;
      return const Offset(size / 2, size / 2) + Offset(math.cos(a), math.sin(a)) * 64;
    }

    return AnimatedBuilder(
      animation: controller,
      builder: (_, _) {
        // 0..0.75 drawing, then a short pause showing the word.
        final t = (controller.value / .75).clamp(0.0, 1.0);
        final reached = (t * (path.length - 1)).floor();
        final frac = t * (path.length - 1) - reached;
        final points = [for (var k = 0; k <= reached; k++) at(path[k])];
        final finger = reached + 1 < path.length
            ? Offset.lerp(at(path[reached]), at(path[reached + 1]), frac)!
            : at(path.last);
        final done = controller.value > .75;
        final word = [for (var k = 0; k <= reached; k++) letters[path[k]]].join();
        return Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: done ? Palette.green : const Color(0xee072f58),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Palette.gold),
            ),
            child: Text(word,
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 3)),
          ),
          const SizedBox(height: 4),
          SizedBox(
            width: size,
            height: size,
            child: Stack(children: [
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0x99021529),
                    border: Border.all(color: Palette.gold, width: 2.4),
                  ),
                ),
              ),
              Positioned.fill(child: CustomPaint(painter: _DemoLine([...points, if (!done) finger]))),
              for (var i = 0; i < letters.length; i++)
                Positioned(
                  left: at(i).dx - 26,
                  top: at(i).dy - 26,
                  child: Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: points.contains(at(i)) ? const Color(0xffffc94d) : Palette.ivory,
                      border: Border.all(color: Palette.goldDeep, width: 2),
                    ),
                    child: Text(letters[i],
                        style: const TextStyle(color: Palette.ink, fontSize: 26, fontWeight: FontWeight.w900)),
                  ),
                ),
              if (!done)
                Positioned(
                  left: finger.dx - 6,
                  top: finger.dy - 4,
                  child: const Icon(Icons.touch_app_rounded, color: Colors.white, size: 40,
                      shadows: [Shadow(color: Colors.black, blurRadius: 6)]),
                ),
            ]),
          ),
        ]);
      },
    );
  }
}

class _DemoLine extends CustomPainter {
  final List<Offset> points;
  _DemoLine(this.points);

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = const Color(0xddffb73b));
  }

  @override
  bool shouldRepaint(_DemoLine old) => true;
}
