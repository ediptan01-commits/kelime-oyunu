import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../meta.dart';
import '../models.dart';
import '../theme.dart';
import '../turkish.dart';
import '../widgets/confetti.dart';
import '../widgets/letter_wheel.dart';

/// Find as many words as possible in 60 seconds; every word adds 3 seconds.
class TimeAttackScreen extends StatefulWidget {
  final int? seed;
  const TimeAttackScreen({super.key, this.seed});

  @override
  State<TimeAttackScreen> createState() => _TimeAttackScreenState();
}

enum _Phase { ready, playing, over }

class _TimeAttackScreenState extends State<TimeAttackScreen> {
  late final math.Random random = math.Random(widget.seed);
  late Puzzle puzzle;
  late List<String> wheel;
  final found = <String>[];
  int points = 0;
  int reward = 0;
  bool record = false;
  _Phase phase = _Phase.ready;
  double left = timeAttackSeconds.toDouble();
  Timer? timer;
  String typed = '';
  String? message;
  Color messageColor = Palette.green;
  Timer? messageTimer;
  bool started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (started) return;
    started = true;
    _newLetters();
  }

  void _newLetters() {
    final content = AppScope.of(context).content;
    final pool = content.levels.where((p) => p.letters.length >= 6).toList();
    puzzle = pool[random.nextInt(pool.length)];
    wheel = puzzle.letters.split('')..shuffle(random);
  }

  @override
  void dispose() {
    timer?.cancel();
    messageTimer?.cancel();
    super.dispose();
  }

  void start() {
    AppScope.of(context).feedback.play('button');
    setState(() {
      phase = _Phase.playing;
      found.clear();
      points = 0;
      left = timeAttackSeconds.toDouble();
    });
    timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted) return;
      setState(() => left -= .1);
      if (left <= 0) _end();
    });
  }

  void _say(String text, Color color) {
    messageTimer?.cancel();
    setState(() {
      message = text;
      messageColor = color;
    });
    messageTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => message = null);
    });
  }

  void submit(String word) {
    if (phase != _Phase.playing) return;
    final scope = AppScope.of(context);
    if (word.length < 3) return _say('En az 3 harf', Palette.red);
    if (found.contains(word)) {
      scope.feedback.play('button');
      return _say('Zaten buldun', const Color(0xffe58e1a));
    }
    if (!scope.content.dictionary.contains(word) || !canForm(word, puzzle.letters)) {
      scope.feedback.error();
      return _say(word, Palette.red);
    }
    scope.feedback.success();
    final gained = word.length * 10 + (word.length >= 6 ? 30 : 0);
    setState(() {
      found.insert(0, word);
      points += gained;
      left = math.min(left + timeAttackBonusSeconds, 99);
    });
    _say('+$gained puan · +$timeAttackBonusSeconds sn', Palette.green);
  }

  Future<void> _end() async {
    timer?.cancel();
    if (phase != _Phase.playing) return;
    final scope = AppScope.of(context);
    final best = scope.progress.timeBest;
    scope.feedback.play('complete');
    setState(() {
      phase = _Phase.over;
      left = 0;
      record = points > best && points > 0;
      reward = scope.progress.recordTimeAttack(words: found.length, points: points);
    });
  }

  void again() {
    setState(() {
      phase = _Phase.ready;
      _newLetters();
    });
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return Scaffold(
      backgroundColor: Palette.navy,
      appBar: AppBar(
        backgroundColor: Palette.navy,
        foregroundColor: Palette.gold,
        centerTitle: true,
        title: const Text('Zamana Karşı', style: TextStyle(fontWeight: FontWeight.w900, color: Palette.gold)),
      ),
      body: SafeArea(
        child: Stack(children: [
          LayoutBuilder(builder: (context, box) {
            final wheelSize = math.min(290.0, math.min(box.maxWidth - 124, box.maxHeight * .42));
            return Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(children: [
                  _Stat(Icons.timer_rounded, '${left.ceil().clamp(0, 99)} sn'),
                  const Spacer(),
                  _Stat(Icons.emoji_events_rounded, '${scope.progress.timeBest}'),
                  const SizedBox(width: 8),
                  _Stat(Icons.star_rounded, '$points'),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: LinearProgressIndicator(
                  value: (left / timeAttackSeconds).clamp(0, 1),
                  minHeight: 10,
                  borderRadius: BorderRadius.circular(6),
                  color: left < 10 ? Palette.red : Palette.gold,
                  backgroundColor: const Color(0xff31577c),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: phase == _Phase.ready
                      ? _intro()
                      : phase == _Phase.over
                          ? _result()
                          : found.isEmpty
                              ? const Center(
                                  child: Text('Bulduğun kelimeler burada görünecek.',
                                      style: TextStyle(color: Colors.white54, fontWeight: FontWeight.w700)))
                              : SingleChildScrollView(
                              child: Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
                                for (final w in found)
                                  Chip(
                                    label: Text(w,
                                        style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
                                    backgroundColor: Palette.ivory,
                                    side: BorderSide.none,
                                  ),
                              ]),
                            ),
                ),
              ),
              SizedBox(
                height: 44,
                child: Center(
                  child: AnimatedOpacity(
                    opacity: (message ?? typed).isEmpty ? 0 : 1,
                    duration: const Duration(milliseconds: 150),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                      decoration: BoxDecoration(
                        color: message != null ? messageColor : const Color(0xee072f58),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Palette.gold, width: 1.4),
                      ),
                      child: Text(message ?? typed,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 2)),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: IgnorePointer(
                  ignoring: phase != _Phase.playing,
                  child: Opacity(
                    opacity: phase == _Phase.playing ? 1 : .45,
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const SizedBox(width: 54),
                      LetterWheel(
                        letters: wheel,
                        size: wheelSize,
                        onChanged: (w) => setState(() => typed = w),
                        onSubmit: submit,
                        onLetter: scope.feedback.tap,
                        theme: scope.progress.theme,
                      ),
                      const SizedBox(width: 8),
                      RoundButton(
                        icon: Icons.shuffle_rounded,
                        tooltip: 'Karıştır',
                        size: 46,
                        onTap: () => setState(() => wheel = [...wheel]..shuffle(random)),
                      ),
                    ]),
                  ),
                ),
              ),
            ]);
          }),
          if (record && phase == _Phase.over) const Positioned.fill(child: Confetti()),
        ]),
      ),
    );
  }

  Widget _intro() => Center(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.timer_rounded, color: Palette.gold, size: 60),
            const SizedBox(height: 8),
            const Text(
              '$timeAttackSeconds saniyede bulabildiğin kadar kelime bul. '
              'Her kelime +$timeAttackBonusSeconds saniye kazandırır; uzun kelimeler daha çok puan getirir.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600, height: 1.35),
            ),
            const SizedBox(height: 6),
            Text(
              'Her kelime 1 altın · bugün kalan: ${timeAttackDailyCap - AppScope.of(context).progress.timeEarnedToday} altın',
              style: const TextStyle(color: Colors.white60, fontSize: 12.5),
            ),
            const SizedBox(height: 16),
            _bigButton('Başla', start),
          ]),
        ),
      );

  Widget _result() => Center(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(record ? 'Yeni rekor!' : 'Süre doldu!',
                style: const TextStyle(color: Palette.gold, fontSize: 28, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text('${found.length} kelime · $points puan',
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
            if (reward > 0)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('+$reward altın',
                    style: const TextStyle(color: Palette.gold, fontSize: 20, fontWeight: FontWeight.w900)),
              ),
            const SizedBox(height: 16),
            _bigButton('Tekrar oyna', again),
          ]),
        ),
      );

  Widget _bigButton(String label, VoidCallback onTap) => SizedBox(
        width: 220,
        height: 54,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Palette.green,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(27),
              side: const BorderSide(color: Palette.gold, width: 2),
            ),
          ),
          onPressed: onTap,
          child: Text(label, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
        ),
      );
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Stat(this.icon, this.text);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: royalBox(radius: 16),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: Palette.gold, size: 18),
          const SizedBox(width: 4),
          Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
        ]),
      );
}
