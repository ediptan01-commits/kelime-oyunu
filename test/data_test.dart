import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kelime_bul/src/meta.dart';
import 'package:kelime_bul/src/models.dart';
import 'package:kelime_bul/src/turkish.dart';

/// Checks every bundled puzzle the way a player would experience it.
void main() {
  final content = GameContent.parse(
    File('assets/data/levels.json').readAsStringSync(),
    File('assets/data/daily.json').readAsStringSync(),
    File('assets/data/dictionary.txt').readAsStringSync(),
    outlineJson: File('assets/data/turkey.json').readAsStringSync(),
  );

  test('every stop has a province and a place on the map of Turkey', () {
    expect(content.outline, isNotEmpty);
    final mainland = content.outline.reduce((a, b) => a.length >= b.length ? a : b);
    expect(mainland.length, greaterThan(200));
    for (final c in content.chapters) {
      expect(c.city, isNotEmpty, reason: c.name);
      expect(quizProvinces, contains(c.city), reason: '${c.name}: ${c.city} missing from quiz provinces');
      expect(c.lat, inInclusiveRange(35.8, 42.2), reason: c.name);
      expect(c.lon, inInclusiveRange(25.9, 44.8), reason: c.name);
    }
  });

  test('stop quiz always offers the right province and two wrong ones', () {
    for (var i = 0; i < content.chapters.length; i++) {
      final c = content.chapters[i];
      final options = quizOptions(i, c.city, c.alsoIn);
      expect(options.toSet().length, 3);
      expect(options, contains(c.city));
      expect(options.where((o) => o == c.city || c.alsoIn.contains(o)).length, 1, reason: c.name);
      expect(quizOptions(i, c.city, c.alsoIn), options, reason: 'same order every time');
    }
  });

  void checkPuzzle(Puzzle p, String name) {
    expect(p.words.toSet().length, p.words.length, reason: '$name has duplicate answers');
    final grid = <String, String>{};
    for (final s in p.slots) {
      expect(content.dictionary, contains(s.word), reason: '$name: ${s.word} not in dictionary');
      expect(canForm(s.word, p.letters), isTrue, reason: '$name: ${s.word} needs letters not in ${p.letters}');
      for (var i = 0; i < s.word.length; i++) {
        final key = s.cell(i);
        expect(grid[key] ?? s.word[i], s.word[i], reason: '$name: letters clash at $key');
        grid[key] = s.word[i];
        final x = s.x + (s.vertical ? 0 : i), y = s.y + (s.vertical ? i : 0);
        expect(x >= 0 && x < p.cols && y >= 0 && y < p.rows, isTrue, reason: '$name: off the board');
      }
    }
    // Every answer must connect to the first one.
    final reached = {0};
    var grew = true;
    while (grew) {
      grew = false;
      for (var i = 0; i < p.slots.length; i++) {
        if (reached.contains(i)) continue;
        final cells = p.slots[i].cells.toSet();
        if (reached.any((j) => p.slots[j].cells.any(cells.contains))) {
          reached.add(i);
          grew = true;
        }
      }
    }
    expect(reached.length, p.slots.length, reason: '$name: crossword is not connected');
  }

  test('50 chapters of 16 levels', () {
    expect(content.chapters.length, 50);
    expect(content.chapters.every((c) => c.levels.length == 16), isTrue);
    expect(content.levelCount, 800);
  });

  test('every level is valid', () {
    for (var i = 0; i < content.levelCount; i++) {
      checkPuzzle(content.levels[i], 'level ${i + 1}');
    }
  });

  test('every daily puzzle is valid', () {
    expect(content.daily.length, greaterThanOrEqualTo(365));
    for (var i = 0; i < content.daily.length; i++) {
      checkPuzzle(content.daily[i], 'daily ${i + 1}');
    }
  });

  test('difficulty grows: early levels are small, late levels are big', () {
    expect(content.levels.first.letters.length, 4);
    expect(content.levels.last.letters.length, 7);
    expect(content.levels.take(16).every((p) => p.slots.length <= 4), isTrue);
    expect(content.levels.skip(500).every((p) => p.letters.length == 7 && p.slots.length >= 7), isTrue);
  });

  test('no puzzle repeats the letters of another', () {
    final keys = [
      for (final p in [...content.levels, ...content.daily]) (p.letters.split('')..sort()).join(),
    ];
    expect(keys.toSet().length, keys.length);
  });

  test('dictionary is upper case and free of blocked words', () {
    expect(content.dictionary.length, greaterThan(20000));
    for (final w in ['KALEM', 'KİTAP', 'IŞIK', 'ÇİÇEK', 'GÜNEŞ']) {
      expect(content.dictionary, contains(w));
    }
    for (final w in ['SİK', 'GÖT', 'OROSPU', 'PİÇ']) {
      expect(content.dictionary, isNot(contains(w)));
    }
    expect(content.dictionary.every((w) => w == trUpper(w.toLowerCase()) || w.contains('I')), isTrue);
  });

  test('chapter photos and facts are present', () {
    for (final c in content.chapters) {
      expect(c.fact.length, greaterThan(40));
      expect(c.photo, startsWith('assets/backgrounds/level_'));
    }
  });
}
