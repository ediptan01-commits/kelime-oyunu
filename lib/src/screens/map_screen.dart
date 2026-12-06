import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../models.dart';
import '../progress.dart';
import '../theme.dart';
import 'chapters_screen.dart';

/// The journey on a map of Turkey: finished stops, the current one and the route.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

/// Stops that are drawn as one pin because they are close together.
class _Cluster {
  final Offset at;
  final List<int> chapters;
  const _Cluster(this.at, this.chapters);
}

class _Projection {
  static const west = 25.6, east = 44.9, south = 35.7, north = 42.3;
  static final _k = math.cos(39 * math.pi / 180);
  final Size size;
  late final double scale;
  late final Offset origin;

  _Projection(this.size) {
    final w = (east - west) * _k, h = north - south;
    scale = math.min(size.width / w, size.height / h);
    origin = Offset((size.width - w * scale) / 2, (size.height - h * scale) / 2);
  }

  Offset point(double lon, double lat) =>
      origin + Offset((lon - west) * _k * scale, (north - lat) * scale);

  double get aspect => (north - south) / ((east - west) * _k);
}

class _MapScreenState extends State<MapScreen> with SingleTickerProviderStateMixin {
  late final pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();

  @override
  void dispose() {
    pulse.dispose();
    super.dispose();
  }

  List<_Cluster> clusters(List<Chapter> chapters, _Projection proj) {
    final result = <(Offset, List<int>)>[];
    for (var i = 0; i < chapters.length; i++) {
      final p = proj.point(chapters[i].lon, chapters[i].lat);
      final near = result.indexWhere((c) => (c.$1 - p).distance < 16);
      if (near >= 0) {
        result[near].$2.add(i);
      } else {
        result.add((p, [i]));
      }
    }
    return [for (final c in result) _Cluster(c.$1, c.$2)];
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final content = scope.content;
    final progress = scope.progress;
    final current = content.chapterOf(progress.unlocked);
    return Scaffold(
      backgroundColor: Palette.navy,
      appBar: AppBar(
        backgroundColor: Palette.navy,
        foregroundColor: Palette.gold,
        centerTitle: true,
        title: Text('Türkiye Haritası  ${progress.postcards.length}/${content.chapters.length}',
            style: const TextStyle(fontWeight: FontWeight.w900, color: Palette.gold)),
      ),
      body: Column(children: [
        Expanded(
          child: LayoutBuilder(builder: (context, box) {
            final width = box.maxWidth - 16;
            final height = math.min(box.maxHeight - 16, width * _Projection(const Size(1, 1)).aspect * 1.05);
            final size = Size(width, height);
            final proj = _Projection(size);
            final pins = clusters(content.chapters, proj);
            return Center(
              child: InteractiveViewer(
                maxScale: 4,
                child: SizedBox.fromSize(
                  size: size,
                  child: GestureDetector(
                    onTapUp: (d) {
                      final hit = pins.where((c) => (c.at - d.localPosition).distance < 22).toList()
                        ..sort((a, b) =>
                            (a.at - d.localPosition).distance.compareTo((b.at - d.localPosition).distance));
                      if (hit.isNotEmpty) _showPin(context, hit.first, current);
                    },
                    child: AnimatedBuilder(
                      animation: pulse,
                      builder: (_, _) => CustomPaint(
                        size: size,
                        painter: _MapPainter(
                          outline: content.outline,
                          proj: proj,
                          pins: pins,
                          chapters: content.chapters,
                          progress: progress,
                          current: current,
                          pulse: pulse.value,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        if (current < content.chapters.length)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => LevelsScreen(chapter: current))),
                child: Ink(
                  padding: const EdgeInsets.all(10),
                  decoration: royalBox(radius: 18),
                  child: Row(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(content.chapters[current].photo,
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox(
                              width: 56, height: 56, child: Icon(Icons.photo, color: Palette.gold))),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Şu anki durak',
                            style: TextStyle(color: Palette.gold, fontSize: 12, fontWeight: FontWeight.w800)),
                        Text('${current + 1}. ${content.chapters[current].name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900)),
                        Text(content.chapters[current].city,
                            style: const TextStyle(color: Colors.white60, fontWeight: FontWeight.w600)),
                      ]),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: Palette.gold),
                  ]),
                ),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Wrap(alignment: WrapAlignment.center, spacing: 16, runSpacing: 6, children: const [
            _Legend(Palette.green, 'Tamamlandı'),
            _Legend(Palette.gold, 'Şu anki durak'),
            _Legend(Color(0xff5d7896), 'Kilitli'),
          ]),
        ),
        const Padding(
          padding: EdgeInsets.only(bottom: 14),
          child: Text('Bir durağa dokun · iki parmakla yakınlaştır',
              style: TextStyle(color: Colors.white54, fontSize: 12)),
        ),
      ]),
    );
  }

  void _showPin(BuildContext context, _Cluster pin, int current) {
    final scope = AppScope.of(context);
    final content = scope.content;
    scope.feedback.play('button');
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Palette.navy,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * .7),
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
            Text(content.chapters[pin.chapters.first].city,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Palette.gold, fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            for (final i in pin.chapters)
              Card(
                color: const Color(0xff0f3157),
                child: ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: i <= current
                        ? Image.asset(content.chapters[i].photo,
                            width: 48, height: 48, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox())
                        : const SizedBox(
                            width: 48, height: 48, child: Icon(Icons.lock_rounded, color: Colors.white38)),
                  ),
                  title: Text('${i + 1}. ${content.chapters[i].name}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                  subtitle: Text(
                    scope.progress.postcards.contains(i)
                        ? 'Tamamlandı'
                        : i == current
                            ? 'Şu anki durak'
                            : i < current
                                ? 'Açık'
                                : 'Kilitli',
                    style: const TextStyle(color: Colors.white60),
                  ),
                  trailing: i <= current ? const Icon(Icons.chevron_right_rounded, color: Palette.gold) : null,
                  onTap: i <= current
                      ? () {
                          Navigator.pop(ctx);
                          Navigator.of(context)
                              .push(MaterialPageRoute<void>(builder: (_) => LevelsScreen(chapter: i)));
                        }
                      : null,
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String text;
  const _Legend(this.color, this.text);

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(color: Colors.white70, fontSize: 12.5, fontWeight: FontWeight.w700)),
      ]);
}

class _MapPainter extends CustomPainter {
  final List<List<double>> outline;
  final _Projection proj;
  final List<_Cluster> pins;
  final List<Chapter> chapters;
  final Progress progress;
  final int current;
  final double pulse;

  _MapPainter({
    required this.outline,
    required this.proj,
    required this.pins,
    required this.chapters,
    required this.progress,
    required this.current,
    required this.pulse,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Land
    final land = Path();
    for (final ring in outline) {
      for (var i = 0; i + 1 < ring.length; i += 2) {
        final p = proj.point(ring[i], ring[i + 1]);
        i == 0 ? land.moveTo(p.dx, p.dy) : land.lineTo(p.dx, p.dy);
      }
      land.close();
    }
    canvas.drawShadow(land, Colors.black, 6, false);
    canvas.drawPath(
        land,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xff2d6a4f), Color(0xff40916c), Color(0xff95a85b)],
          ).createShader(Offset.zero & size));
    canvas.drawPath(
        land,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xffffce66));

    // Route through the stops reached so far
    final route = Path();
    for (var i = 0; i <= current && i < chapters.length; i++) {
      final p = proj.point(chapters[i].lon, chapters[i].lat);
      i == 0 ? route.moveTo(p.dx, p.dy) : route.lineTo(p.dx, p.dy);
    }
    final dash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xeeffffff);
    for (final metric in route.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 9) {
        canvas.drawPath(metric.extractPath(d, math.min(d + 5, metric.length)), dash);
      }
    }

    // Pins
    for (final pin in pins) {
      final done = pin.chapters.every(progress.postcards.contains);
      final hasCurrent = pin.chapters.contains(current);
      final open = pin.chapters.any((c) => c <= current);
      final color = hasCurrent
          ? const Color(0xffffce66)
          : done
              ? const Color(0xff16b04a)
              : open
                  ? const Color(0xff3aa0ff)
                  : const Color(0xff5d7896);
      if (hasCurrent) {
        canvas.drawCircle(pin.at, 10 + 14 * pulse,
            Paint()..color = const Color(0xffffce66).withValues(alpha: (1 - pulse) * .6));
      }
      final r = pin.chapters.length > 1 ? 10.0 : 7.0;
      canvas.drawCircle(pin.at, r + 2, Paint()..color = Colors.white);
      canvas.drawCircle(pin.at, r, Paint()..color = color);
      if (pin.chapters.length > 1) {
        final tp = TextPainter(
          text: TextSpan(
            text: '${pin.chapters.length}',
            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, pin.at - Offset(tp.width / 2, tp.height / 2));
      }
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) => true;
}
