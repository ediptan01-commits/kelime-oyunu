import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kelime_bul/main.dart';
import 'package:kelime_bul/src/models.dart';
import 'package:kelime_bul/src/progress.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  GameContent content() => GameContent.parse(
        File('assets/data/levels.json').readAsStringSync(),
        File('assets/data/daily.json').readAsStringSync(),
        File('assets/data/dictionary.txt').readAsStringSync(),
      );

  testWidgets('home shows the brand, play button and daily card', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 860));
    final progress = Progress()..soundOn = false;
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
      final progress = Progress()..soundOn = false..unlocked = 250;
      await tester.pumpWidget(KelimeBulApp(content: data, progress: progress));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oyna'));
      await tester.pumpAndSettle();
      expect(find.text(data.chapters[data.chapterOf(250)].name), findsOneWidget);
      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      for (final label in ['Bölümler', 'Albüm', 'Başarılar']) {
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    });
  }

  testWidgets('playing the first level and solving it by typing', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 860));
    final data = content();
    final progress = Progress()..soundOn = false..hapticsOn = false;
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
