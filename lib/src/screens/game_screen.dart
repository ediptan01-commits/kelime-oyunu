import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../game_session.dart';
import '../meta.dart';
import '../models.dart';
import '../progress.dart';
import '../theme.dart';
import '../widgets/crossword_board.dart';
import '../widgets/dialogs.dart';
import '../widgets/letter_wheel.dart';

/// Plays one level, or today's daily puzzle when [day] is given.
class GameScreen extends StatefulWidget {
  final int? level;
  final DateTime? day;
  const GameScreen.level(int this.level, {super.key}) : day = null;
  const GameScreen.daily(DateTime this.day, {super.key}) : level = null;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

enum _Pill { idle, typing, good, bonus, repeat, bad }

class _GameScreenState extends State<GameScreen> {
  final random = math.Random();
  late AppScope scope;
  late GameSession session;
  late List<String> wheel;
  late String photo;
  late String title;
  late String subtitle;
  bool ready = false;

  String typed = '';
  String pillWord = '';
  _Pill pill = _Pill.idle;
  Timer? pillTimer;
  int shake = 0;
  Set<String> flashing = {};
  Timer? flashTimer;
  String? toast;
  Timer? toastTimer;
  bool targeting = false;
  bool finished = false;
  List<String> fresh = const [];
  int freshId = 0;
  int combo = 0;
  DateTime? lastFound;

  bool get isDaily => widget.day != null;
  Progress get progress => scope.progress;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ready) return;
    ready = true;
    scope = AppScope.of(context);
    final content = scope.content;
    final Puzzle puzzle;
    final String key;
    if (isDaily) {
      final number = dailyNumber(widget.day!);
      puzzle = content.daily[(number - 1) % content.daily.length];
      key = Progress.dailyKey(widget.day!);
      photo = content.chapters[number % content.chapters.length].photo;
      title = 'Günlük Bulmaca';
      subtitle = '#$number';
    } else {
      final level = widget.level!;
      final chapter = content.chapters[content.chapterOf(level)];
      puzzle = content.levels[level];
      key = Progress.levelKey(level);
      photo = chapter.photo;
      title = chapter.name;
      subtitle = 'Bölüm ${level + 1} · ${content.levelInChapter(level) + 1}/${content.levelsPerChapter}';
    }
    session = GameSession(puzzle, progress.puzzle(key), content.dictionary);
    wheel = puzzle.letters.split('')..shuffle(random);
    if (session.isComplete) {
      // Saved as finished but not yet rewarded (e.g. app closed mid-dialog).
      WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
    }
  }

  @override
  void dispose() {
    pillTimer?.cancel();
    flashTimer?.cancel();
    toastTimer?.cancel();
    super.dispose();
  }

  // ------------------------------------------------------------- feedback
  void showToast(String text) {
    toastTimer?.cancel();
    setState(() => toast = text);
    toastTimer = Timer(const Duration(milliseconds: 1700), () {
      if (mounted) setState(() => toast = null);
    });
  }

  void showPill(String word, _Pill state) {
    pillTimer?.cancel();
    setState(() {
      pillWord = word;
      pill = state;
      if (state == _Pill.bad) shake++;
    });
    pillTimer = Timer(const Duration(milliseconds: 750), () {
      if (mounted) setState(() => pill = typed.isEmpty ? _Pill.idle : _Pill.typing);
    });
  }

  void flash(Iterable<String> cells) {
    flashTimer?.cancel();
    setState(() => flashing = cells.toSet());
    flashTimer = Timer(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => flashing = {});
    });
  }

  // ------------------------------------------------------------- actions
  void onTyped(String word) {
    pillTimer?.cancel();
    setState(() {
      typed = word;
      pill = word.isEmpty ? _Pill.idle : _Pill.typing;
    });
  }

  void onSubmit(String word) {
    if (finished) return;
    if (targeting) setState(() => targeting = false);
    final fb = scope.feedback;
    switch (session.guess(word)) {
      case GuessResult.tooShort:
        fb.error();
        showPill(word, _Pill.bad);
        showToast('Kelimeler en az 3 harfli olmalı');
      case GuessResult.found:
        fb.success();
        progress.recordWord(word);
        progress.tutorialDone = true;
        showPill(word, _Pill.good);
        final slot = session.puzzle.slots.firstWhere((s) => s.word == word);
        flyIn(slot.cells);
        _combo();
        progress.save();
        if (session.isComplete) _finish();
      case GuessResult.alreadyFound:
        fb.play('button');
        showPill(word, _Pill.repeat);
        flash(session.puzzle.slots.firstWhere((s) => s.word == word).cells);
      case GuessResult.bonus:
        fb.play('bonus');
        final paid = progress.recordBonus();
        progress.save();
        showPill(word, _Pill.bonus);
        showToast(paid
            ? 'Bonus kavanozu doldu! +${Economy.bonusJarReward + Economy.bonusWord} altın'
            : 'Bonus kelime! +${Economy.bonusWord} altın');
      case GuessResult.alreadyBonus:
        fb.play('button');
        showPill(word, _Pill.repeat);
        showToast('Bu bonus kelimeyi zaten buldun');
      case GuessResult.notAWord:
        fb.error();
        showPill(word, _Pill.bad);
    }
  }

  /// Letters of a found word fly from the word bubble into their cells.
  void flyIn(Iterable<String> cells) {
    setState(() {
      fresh = cells.toList();
      freshId++;
    });
  }

  /// Answers found within a few seconds of each other build a combo.
  void _combo() {
    final now = DateTime.now();
    final quick = lastFound != null && now.difference(lastFound!).inSeconds < Economy.comboWindowSeconds;
    combo = quick ? combo + 1 : 1;
    lastFound = now;
    final bonus = progress.recordCombo(combo);
    if (bonus > 0) {
      scope.feedback.play('bonus');
      showToast('Kombo x$combo! +$bonus altın');
    }
  }

  void shuffle() {
    scope.feedback.play('shuffle');
    setState(() {
      final before = wheel.join();
      for (var i = 0; i < 5 && wheel.join() == before; i++) {
        wheel = [...wheel]..shuffle(random);
      }
    });
  }

  void letterHint() {
    if (finished) return;
    setState(() => targeting = false);
    if (!progress.canPayHint(Economy.letterHint)) return unawaited(_noCoins());
    final cell = session.revealLetter();
    if (cell == null) return;
    progress.payHint(Economy.letterHint);
    _afterReveal([cell]);
  }

  /// Opens the whole first unsolved word.
  void wordHint() {
    if (finished) return;
    setState(() => targeting = false);
    if (!progress.canPayHint(Economy.wordHint)) return unawaited(_noCoins());
    final cells = session.revealWord();
    if (cells.isEmpty) return;
    progress.payHint(Economy.wordHint);
    _afterReveal(cells);
  }

  /// Opens a few random letters all over the board.
  void rocketHint() {
    if (finished) return;
    setState(() => targeting = false);
    if (!progress.canPayHint(Economy.rocketHint)) return unawaited(_noCoins());
    final cells = session.revealRandom(Economy.rocketLetters, random);
    if (cells.isEmpty) return;
    progress.payHint(Economy.rocketHint);
    _afterReveal(cells);
  }

  void toggleTarget() {
    if (finished) return;
    if (!targeting && !progress.canPayHint(Economy.targetHint)) return unawaited(_noCoins());
    scope.feedback.play('button');
    setState(() => targeting = !targeting);
    if (targeting) showToast('Açmak istediğin kutuya dokun');
  }

  void revealTarget(String cell) {
    if (!targeting || session.revealCell(cell) == null) return;
    progress.payHint(Economy.targetHint);
    setState(() => targeting = false);
    _afterReveal([cell]);
  }

  void _afterReveal(List<String> cells) {
    scope.feedback.play('hint');
    session.collectCompletedByHints();
    progress.save();
    flash(cells);
    if (session.isComplete) _finish();
  }

  Future<void> _noCoins() async {
    scope.feedback.error();
    final ads = scope.ads;
    if (!ads.ready || progress.adsLeft <= 0) {
      showToast('Yeterli altının yok. Bonus kelimeler altın kazandırır!');
      return;
    }
    final watch = await offerAd(context,
        title: 'Altının yetmiyor',
        message: 'Kısa bir reklam izle, 1 ücretsiz ipucu kazan. '
            'Sonraki ipucunu bedava kullanırsın.');
    if (!watch || !mounted) return;
    if (await ads.show()) {
      progress.rewardAdHint();
      scope.feedback.play('complete');
      if (mounted) setState(() {});
      showToast('1 ücretsiz ipucu kazandın!');
    } else {
      showToast('Reklam tamamlanmadı, ödül verilmedi.');
    }
  }

  Future<void> _finish() async {
    if (finished) return;
    setState(() => finished = true);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    scope.feedback.play('complete');
    final content = scope.content;
    if (isDaily) {
      final coins = progress.completeDaily(widget.day!);
      progress.save();
      await showDailyComplete(
        context,
        number: dailyNumber(widget.day!),
        words: session.puzzle.slots.length,
        bonus: session.state.bonus.length,
        hints: session.state.hintsUsed,
        streak: progress.dailyStreak,
        coins: coins,
      );
      if (!mounted) return;
      await _levelUps();
      if (mounted) Navigator.of(context).pop(true);
      return;
    }
    final level = widget.level!;
    final stars = session.stars;
    final bonus = session.state.bonus.length;
    final coins = progress.completeLevel(level, stars, levelCount: content.levelCount);
    final chapterIndex = content.chapterOf(level);
    final chapterDone = content.levelInChapter(level) == content.levelsPerChapter - 1;
    final postcard = chapterDone && progress.collectPostcard(chapterIndex);
    progress.save();
    final hasNext = level + 1 < content.levelCount;
    await showLevelComplete(context,
        level: level,
        stars: stars,
        coins: coins,
        words: session.puzzle.slots.length,
        bonus: bonus,
        hasNext: hasNext);
    if (!mounted) return;
    await _levelUps();
    if (!mounted) return;
    if (postcard) {
      scope.feedback.play('complete');
      final chapter = content.chapters[chapterIndex];
      await showPostcard(context, chapter, chapterIndex, coins: Economy.chapterReward);
      if (!mounted) return;
      if (!progress.quizAnswered.contains(chapterIndex)) {
        await showQuiz(context,
            chapter: chapter, index: chapterIndex, onAnswer: (ok) => progress.answerQuiz(chapterIndex, ok));
        if (!mounted) return;
      }
    }
    if (hasNext) {
      Navigator.of(context).pushReplacement(PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, _, _) => GameScreen.level(level + 1),
        transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
      ));
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _levelUps() async {
    for (final level in progress.claimLevelUps()) {
      if (!mounted) return;
      scope.feedback.play('complete');
      await showLevelUp(context, level: level, coins: levelUpReward(level));
    }
  }

  void showBonusWords() {
    scope.feedback.play('button');
    final found = session.state.bonus.toList()..sort();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Palette.ivory,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('Bonus kelimeler',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text(
              'Bulmacada olmayan ama sözlükte bulunan kelimeler bonus sayılır. '
              'Her biri ${Economy.bonusWord} altın; her ${Economy.bonusJarSize} bonusta kavanoz dolar ve '
              '${Economy.bonusJarReward} altın daha kazanırsın.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 14),
            LinearProgressIndicator(
              value: progress.bonusJar / Economy.bonusJarSize,
              minHeight: 10,
              borderRadius: BorderRadius.circular(6),
              color: Palette.blue,
              backgroundColor: const Color(0x223aa0ff),
            ),
            const SizedBox(height: 4),
            Text('Kavanoz: ${progress.bonusJar}/${Economy.bonusJarSize}',
                textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 14),
            Text('Bu bulmacada: ${found.length}/${session.puzzle.bonusCount}',
                textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            if (found.isEmpty)
              const Text('Henüz bonus kelime bulmadın.', textAlign: TextAlign.center)
            else
              Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
                for (final w in found)
                  Chip(
                    label: Text(w, style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1)),
                    backgroundColor: const Color(0xffdcefff),
                    side: BorderSide.none,
                  ),
              ]),
          ]),
        ),
      ),
    );
  }

  // ------------------------------------------------------------- layout
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PhotoBackground(
        photo: photo,
        darken: .3,
        child: SafeArea(
          child: ListenableBuilder(
            listenable: progress,
            builder: (context, _) => LayoutBuilder(builder: (context, box) {
              final wheelSize = math.min(300.0, math.min(box.maxWidth - 140, box.maxHeight * .36));
              final button = box.maxHeight < 700 ? 46.0 : 52.0;
              final gap = box.maxHeight < 700 ? 10.0 : 16.0;
              final theme = progress.theme;
              return Column(children: [
                _topBar(),
                Expanded(child: _boardArea()),
                _pill(),
                if (!progress.tutorialDone && !isDaily && widget.level == 0) _tutorial(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 14),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Column(mainAxisSize: MainAxisSize.min, children: [
                      RoundButton(icon: Icons.shuffle_rounded, tooltip: 'Karıştır', size: button, onTap: shuffle),
                      SizedBox(height: gap),
                      _hintButton(Icons.rocket_launch_rounded, '${Economy.rocketLetters} rastgele harf aç',
                          Economy.rocketHint, button, rocketHint),
                      SizedBox(height: gap),
                      _bonusButton(button),
                    ]),
                    LetterWheel(
                      letters: wheel,
                      size: wheelSize,
                      onChanged: onTyped,
                      onSubmit: onSubmit,
                      onLetter: scope.feedback.tap,
                      theme: theme,
                    ),
                    Column(mainAxisSize: MainAxisSize.min, children: [
                      _hintButton(Icons.lightbulb_rounded, 'Harf aç', Economy.letterHint, button, letterHint),
                      SizedBox(height: gap),
                      _hintButton(Icons.ads_click_rounded, 'Seçtiğin kutuyu aç', Economy.targetHint, button,
                          toggleTarget,
                          active: targeting),
                      SizedBox(height: gap),
                      _hintButton(Icons.spellcheck_rounded, 'Bir kelimeyi tamamen aç', Economy.wordHint, button,
                          wordHint),
                    ]),
                  ]),
                ),
              ]);
            }),
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    final solved = session.state.solved.length, total = session.puzzle.slots.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      child: Row(children: [
        RoundButton(
          icon: Icons.arrow_back_rounded,
          tooltip: 'Geri',
          size: 44,
          onTap: () {
            scope.feedback.play('button');
            Navigator.of(context).pop();
          },
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(children: [
            Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    shadows: [Shadow(color: Colors.black, blurRadius: 6)])),
            const SizedBox(height: 2),
            Text('$subtitle  ·  $solved/$total kelime',
                style: const TextStyle(
                    color: Palette.gold,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    shadows: [Shadow(color: Colors.black, blurRadius: 6)])),
          ]),
        ),
        const SizedBox(width: 10),
        CoinChip(progress.coins),
      ]),
    );
  }

  Widget _boardArea() {
    return Stack(children: [
      Positioned.fill(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: CrosswordBoard(
            puzzle: session.puzzle,
            visible: session.visibleCells,
            flashing: flashing,
            targeting: targeting,
            onCellTap: revealTarget,
            theme: progress.theme,
            fresh: fresh,
            freshId: freshId,
          ),
        ),
      ),
      Positioned(
        top: 4,
        left: 24,
        right: 24,
        child: IgnorePointer(
          child: AnimatedOpacity(
            opacity: toast == null ? 0 : 1,
            duration: const Duration(milliseconds: 200),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                decoration: royalBox(radius: 18),
                child: Text(toast ?? '',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
              ),
            ),
          ),
        ),
      ),
    ]);
  }

  Widget _pill() {
    final word = pill == _Pill.typing ? typed : pillWord;
    final color = switch (pill) {
      _Pill.idle || _Pill.typing => const Color(0xee072f58),
      _Pill.good => Palette.green,
      _Pill.bonus => Palette.blue,
      _Pill.repeat => const Color(0xffe58e1a),
      _Pill.bad => Palette.red,
    };
    return SizedBox(
      height: 50,
      child: Center(
        child: TweenAnimationBuilder<double>(
          key: ValueKey(shake),
          tween: Tween(begin: shake == 0 ? 1 : 0, end: 1),
          duration: const Duration(milliseconds: 420),
          builder: (_, t, child) => Transform.translate(
            offset: Offset(math.sin(t * math.pi * 6) * 10 * (1 - t), 0),
            child: child,
          ),
          child: AnimatedOpacity(
            opacity: pill == _Pill.idle ? 0 : 1,
            duration: const Duration(milliseconds: 150),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Palette.gold, width: 1.5),
                boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 8)],
              ),
              child: Text(word,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 3)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tutorial() => Container(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: royalBox(radius: 14),
        child: const Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.touch_app_rounded, color: Palette.gold),
          SizedBox(width: 8),
          Flexible(
            child: Text('Parmağını harflerin üzerinde gezdir ve kaldır. Ya da harflere tek tek dokunup ✓ ile onayla.',
                style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700)),
          ),
        ]),
      );

  /// A hint button; shows the price, or the free hints left when there are any.
  Widget _hintButton(IconData icon, String what, int price, double size, VoidCallback onTap, {bool active = false}) {
    final free = progress.freeHints;
    return RoundButton(
      icon: icon,
      tooltip: free > 0 ? '$what (ücretsiz ipucu)' : '$what ($price altın)',
      badge: free > 0 ? '🎁$free' : '$price',
      badgeColor: free > 0 ? const Color(0xffb6f5c8) : null,
      size: size,
      active: active,
      onTap: onTap,
    );
  }

  Widget _bonusButton(double size) {
    final count = session.state.bonus.length;
    return Stack(clipBehavior: Clip.none, children: [
      SizedBox(
        width: size,
        height: size,
        child: CircularProgressIndicator(
          value: progress.bonusJar / Economy.bonusJarSize,
          strokeWidth: 4,
          color: Palette.blue,
          backgroundColor: Colors.white24,
        ),
      ),
      Positioned.fill(
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Material(
            color: const Color(0xe6072f58),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: showBonusWords,
              child: const Icon(Icons.diamond_rounded, color: Color(0xff8fd0ff), size: 24),
            ),
          ),
        ),
      ),
      if (count > 0)
        Positioned(
          right: -6,
          bottom: -6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(color: Palette.blue, borderRadius: BorderRadius.circular(10)),
            child: Text('$count',
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900)),
          ),
        ),
    ]);
  }
}
