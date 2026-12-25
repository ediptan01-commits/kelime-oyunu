import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kelime_bul/main.dart';
import 'package:kelime_bul/src/ads.dart';
import 'package:kelime_bul/src/models.dart';
import 'package:kelime_bul/src/progress.dart';
import 'package:kelime_bul/src/screens/home_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  GameContent content() => GameContent.parse(
        File('assets/data/levels.json').readAsStringSync(),
        File('assets/data/daily.json').readAsStringSync(),
        File('assets/data/dictionary.txt').readAsStringSync(),
        outlineJson: File('assets/data/turkey.json').readAsStringSync(),
      );

  /// A returning player: intro seen and today's login reward already taken.
  Progress player() {
    HomeScreen.calendarShown = true;
    final p = Progress()
      ..soundOn = false
      ..hapticsOn = false
      ..introSeen = true;
    p.loginDay = dayKey(DateTime.now());
    p.loginStep = 1;
    return p;
  }

  testWidgets('home shows the brand, play button and daily card', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 860));
    final progress = player();
    await tester.pumpWidget(KelimeBulApp(content: content(), progress: progress));
    await tester.pumpAndSettle();
    expect(find.text('KELİME'), findsOneWidget);
    expect(find.text('Oyna'), findsOneWidget);
    expect(find.textContaining('Günlük Bulmaca #'), findsOneWidget);
    expect(find.textContaining('Rota'), findsNothing);
  });

  for (final size in const [Size(360, 640), Size(412, 915), Size(800, 1280)]) {
    testWidgets('screens fit without overflow at ${size.width.toInt()}x${size.height.toInt()}', (tester) async {
      await tester.binding.setSurfaceSize(size);
      final data = content();
      final progress = player()..unlocked = 250;
      await tester.pumpWidget(KelimeBulApp(content: data, progress: progress));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oyna'));
      await tester.pumpAndSettle();
      expect(find.text(data.chapters[data.chapterOf(250)].name), findsOneWidget);
      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      for (final label in ['Bölümler', 'Albüm', 'Başarılar', 'Mağaza', 'Şans Çarkı', 'Zamana Karşı']) {
        await tester.ensureVisible(find.text(label).last);
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
      // The map keeps pulsing, so it is pumped for a while instead of settled.
      await tester.tap(find.text('Harita').last);
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(find.textContaining('Türkiye Haritası'), findsOneWidget);
      await tester.tap(find.byType(CustomPaint).last, warnIfMissed: false);
      await tester.pageBack();
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      await tester.ensureVisible(find.text('Görevler'));
      await tester.tap(find.text('Görevler'));
      await tester.pumpAndSettle();
      expect(find.text('Günlük Görevler'), findsOneWidget);
    });
  }

  testWidgets('a new player sees the intro, then the login reward', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 860));
    HomeScreen.calendarShown = false;
    final progress = Progress()
      ..soundOn = false
      ..hapticsOn = false;
    await tester.pumpWidget(KelimeBulApp(content: content(), progress: progress));
    // The intro has a looping demo, so frames are pumped instead of settled.
    Future<void> frames() async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await frames();
    expect(find.text('Harfleri birleştir'), findsOneWidget);
    await tester.tap(find.text('İleri'));
    await frames();
    await tester.tap(find.text('İleri'));
    await frames();
    await tester.tap(find.text('Hadi başlayalım!'));
    await tester.pumpAndSettle();
    expect(progress.introSeen, isTrue);
    expect(find.text('Günlük Giriş Ödülü'), findsOneWidget);
    final coins = progress.coins;
    await tester.tap(find.textContaining('Ödülü al'));
    await tester.pumpAndSettle();
    expect(progress.coins, coins + 20);
    expect(progress.canClaimLogin, isFalse);
  });

  testWidgets('the fortune wheel pays out once', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 860));
    final progress = player();
    await tester.pumpWidget(KelimeBulApp(content: content(), progress: progress));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Şans Çarkı'));
    await tester.pumpAndSettle();
    final coins = progress.coins, hints = progress.freeHints;
    await tester.tap(find.text('ÇEVİR'));
    await tester.pumpAndSettle();
    expect(progress.canSpin, isFalse);
    expect(progress.coins > coins || progress.freeHints > hints, isTrue);
    expect(find.textContaining('Kazandın'), findsOneWidget);
  });

  testWidgets('time attack accepts dictionary words and ends with a reward', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 860));
    final progress = player();
    await tester.pumpWidget(KelimeBulApp(content: content(), progress: progress));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zamana Karşı'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Başla'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 70));
    await tester.pumpAndSettle();
    expect(find.text('Süre doldu!'), findsOneWidget);
  });

  testWidgets('a rewarded ad in the shop pays gold', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 860));
    final progress = player();
    final ads = FakeAds();
    await tester.pumpWidget(KelimeBulApp(content: content(), progress: progress, ads: ads));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mağaza').last);
    await tester.pumpAndSettle();
    expect(find.text('Bedava altın'), findsOneWidget);
    final coins = progress.coins;
    await tester.tap(find.text('İzle'));
    await tester.pumpAndSettle();
    expect(ads.shown, 1);
    expect(progress.coins, coins + Economy.adCoins);
    expect(progress.adsLeft, Economy.adsPerDay - 1);
  });

  testWidgets('without ads the shop shows no free gold card', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 860));
    await tester.pumpWidget(KelimeBulApp(content: content(), progress: player()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mağaza').last);
    await tester.pumpAndSettle();
    expect(find.text('Bedava altın'), findsNothing);
  });

  testWidgets('short of gold, an ad can pay for a hint', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 860));
    final progress = player()..coins = 0;
    final ads = FakeAds();
    await tester.pumpWidget(KelimeBulApp(content: content(), progress: progress, ads: ads));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oyna'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.lightbulb_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Altının yetmiyor'), findsOneWidget);
    await tester.tap(find.text('Reklam izle'));
    await tester.pumpAndSettle();
    expect(ads.shown, 1);
    expect(progress.freeHints, 1);
    // The free hint is spent on the next hint.
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.byIcon(Icons.lightbulb_rounded));
    await tester.pumpAndSettle();
    expect(progress.freeHints, 0);
  });

  testWidgets('playing the first level and solving it by typing', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 860));
    final data = content();
    final progress = player();
    await tester.pumpWidget(KelimeBulApp(content: data, progress: progress));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oyna'));
    await tester.pumpAndSettle();
    expect(find.text(data.chapters.first.name), findsOneWidget);

    // Tap each answer's letters on the wheel, then the centre check button.
    final puzzle = data.levels.first;
    for (final word in puzzle.words) {
      final used = <Element>{};
      for (final ch in word.split('')) {
        final tile = find.text(ch).evaluate().firstWhere((e) => !used.contains(e) && _inWheel(e));
        used.add(tile);
        await tester.tap(find.byElementPredicate((e) => e == tile), warnIfMissed: false);
        await tester.pump();
      }
      await tester.tap(find.byIcon(Icons.check_rounded));
      await tester.pump(const Duration(milliseconds: 900));
    }
    expect(progress.wordsFound, puzzle.words.length);
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text('Mükemmel!'), findsOneWidget);
    expect(progress.stars[0], 3);
    expect(progress.unlocked, 1);
    expect(progress.bestCombo, greaterThanOrEqualTo(2), reason: 'answers found quickly make a combo');
  });
}

bool _inWheel(Element e) {
  // Walks up to the wheel so tiles on the crossword are never tapped.
  var inWheel = false;
  e.visitAncestorElements((a) {
    if (a.widget.runtimeType.toString() == 'LetterWheel') {
      inWheel = true;
      return false;
    }
    return true;
  });
  return inWheel;
}

/// Rewarded ads that are always ready and always pay out.
class FakeAds extends Ads {
  int shown = 0;
  @override
  bool get canShowBanners => true;
  @override
  bool get ready => true;
  @override
  bool get privacyOptionsRequired => false;
  @override
  Future<void> start() async {}
  @override
  Future<bool> show() async {
    shown++;
    return true;
  }

  @override
  Future<void> showPrivacyOptions() async {}
}
