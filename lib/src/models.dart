import 'dart:convert';

import 'package:flutter/services.dart';

/// A cell on the crossword, written as "x,y" so it can be stored in JSON.
String cellKey(int x, int y) => '$x,$y';

/// One answer placed on the crossword.
class Slot {
  final String word;
  final int x, y;
  final bool vertical;
  const Slot(this.word, this.x, this.y, this.vertical);

  String cell(int i) => cellKey(x + (vertical ? 0 : i), y + (vertical ? i : 0));
  Iterable<String> get cells sync* {
    for (var i = 0; i < word.length; i++) {
      yield cell(i);
    }
  }
}

/// A complete puzzle: wheel letters and a pre-laid crossword.
class Puzzle {
  final String letters;
  final List<Slot> slots;
  final int cols, rows;
  final int bonusCount;
  late final Map<String, String> cells = {
    for (final s in slots)
      for (var i = 0; i < s.word.length; i++) s.cell(i): s.word[i],
  };

  Puzzle({
    required this.letters,
    required this.slots,
    required this.cols,
    required this.rows,
    this.bonusCount = 0,
  });

  List<String> get words => [for (final s in slots) s.word];

  factory Puzzle.fromJson(Map<String, dynamic> json) => Puzzle(
        letters: json['letters'] as String,
        slots: [
          for (final s in json['slots'] as List)
            Slot(s[0] as String, s[1] as int, s[2] as int, s[3] == 1),
        ],
        cols: json['cols'] as int,
        rows: json['rows'] as int,
        bonusCount: (json['bonusCount'] as int?) ?? 0,
      );
}

/// A group of levels sharing one photo and one postcard.
class Chapter {
  final String name;
  final String fact;
  final String photo;
  final List<Puzzle> levels;

  /// Province of the stop, and other provinces it also lies in.
  final String city;
  final List<String> alsoIn;
  final double lat, lon;
  const Chapter(this.name, this.fact, this.photo, this.levels,
      {this.city = '', this.alsoIn = const [], this.lat = 0, this.lon = 0});
}

/// Everything the game reads from its bundled data files.
class GameContent {
  final List<Chapter> chapters;
  final List<Puzzle> daily;
  final Set<String> dictionary;

  /// Outline of Turkey for the map: rings of [lon, lat, lon, lat, ...].
  final List<List<double>> outline;
  late final List<Puzzle> levels = [for (final c in chapters) ...c.levels];

  GameContent(this.chapters, this.daily, this.dictionary, {this.outline = const []});

  int get levelCount => levels.length;
  int get levelsPerChapter => chapters.first.levels.length;
  int chapterOf(int level) => level ~/ levelsPerChapter;
  int levelInChapter(int level) => level % levelsPerChapter;
  int firstLevelOf(int chapter) => chapter * levelsPerChapter;

  static GameContent parse(String levelsJson, String dailyJson, String dictionaryText, {String? outlineJson}) {
    final levels = jsonDecode(levelsJson) as Map<String, dynamic>;
    final daily = jsonDecode(dailyJson) as Map<String, dynamic>;
    return GameContent(
      [
        for (final c in levels['chapters'] as List)
          Chapter(
            c['name'] as String,
            c['fact'] as String,
            c['photo'] as String,
            [for (final p in c['levels'] as List) Puzzle.fromJson(p as Map<String, dynamic>)],
            city: c['city'] as String? ?? '',
            alsoIn: (c['also'] as List? ?? const []).cast<String>(),
            lat: (c['lat'] as num? ?? 0).toDouble(),
            lon: (c['lon'] as num? ?? 0).toDouble(),
          ),
      ],
      [for (final p in daily['puzzles'] as List) Puzzle.fromJson(p as Map<String, dynamic>)],
      dictionaryText.split('\n').where((w) => w.isNotEmpty).toSet(),
      outline: outlineJson == null
          ? const []
          : [
              for (final r in (jsonDecode(outlineJson) as Map<String, dynamic>)['rings'] as List)
                [for (final v in r as List) (v as num).toDouble()],
            ],
    );
  }

  static Future<GameContent> load(AssetBundle bundle) async {
    final results = await Future.wait([
      bundle.loadString('assets/data/levels.json'),
      bundle.loadString('assets/data/daily.json'),
      bundle.loadString('assets/data/dictionary.txt'),
      bundle.loadString('assets/data/turkey.json'),
    ]);
    return parse(results[0], results[1], results[2], outlineJson: results[3]);
  }
}
