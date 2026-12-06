import 'dart:math' as math;

import 'models.dart';
import 'turkish.dart';

/// Progress inside one puzzle; stored so a player can leave and come back.
class PuzzleState {
  final Set<String> solved;
  final Set<String> bonus;
  final Set<String> revealed;
  int hintsUsed;

  PuzzleState({Set<String>? solved, Set<String>? bonus, Set<String>? revealed, this.hintsUsed = 0})
      : solved = solved ?? <String>{},
        bonus = bonus ?? <String>{},
        revealed = revealed ?? <String>{};

  Map<String, dynamic> toJson() => {
        's': solved.toList(),
        'b': bonus.toList(),
        'r': revealed.toList(),
        'h': hintsUsed,
      };

  factory PuzzleState.fromJson(Map<String, dynamic> json) => PuzzleState(
        solved: {...(json['s'] as List? ?? const []).cast<String>()},
        bonus: {...(json['b'] as List? ?? const []).cast<String>()},
        revealed: {...(json['r'] as List? ?? const []).cast<String>()},
        hintsUsed: (json['h'] as int?) ?? 0,
      );
}

enum GuessResult { tooShort, found, alreadyFound, bonus, alreadyBonus, notAWord }

/// The rules of a single puzzle, independent of any widget.
class GameSession {
  final Puzzle puzzle;
  final PuzzleState state;
  final Set<String> dictionary;

  GameSession(this.puzzle, this.state, this.dictionary);

  bool get isComplete => puzzle.slots.every((s) => state.solved.contains(s.word));

  /// Stars for a finished puzzle: fewer hints, more stars.
  int get stars => state.hintsUsed == 0 ? 3 : (state.hintsUsed <= 2 ? 2 : 1);

  Set<String> get visibleCells {
    final shown = <String>{...state.revealed};
    for (final s in puzzle.slots) {
      if (state.solved.contains(s.word)) shown.addAll(s.cells);
    }
    return shown;
  }

  GuessResult guess(String word) {
    if (word.length < 3) return GuessResult.tooShort;
    if (puzzle.words.contains(word)) {
      if (state.solved.contains(word)) return GuessResult.alreadyFound;
      state.solved.add(word);
      return GuessResult.found;
    }
    if (dictionary.contains(word) && canForm(word, puzzle.letters)) {
      if (state.bonus.contains(word)) return GuessResult.alreadyBonus;
      state.bonus.add(word);
      return GuessResult.bonus;
    }
    return GuessResult.notAWord;
  }

  /// Hidden cells, in reading order of the answers.
  List<String> get hiddenCells {
    final shown = visibleCells;
    final hidden = <String>[];
    for (final s in puzzle.slots) {
      for (final c in s.cells) {
        if (!shown.contains(c) && !hidden.contains(c)) hidden.add(c);
      }
    }
    return hidden;
  }

  /// Opens one letter, preferring the first unsolved word so hints feel useful.
  String? revealLetter() {
    final shown = visibleCells;
    for (final s in puzzle.slots) {
      if (state.solved.contains(s.word)) continue;
      final hidden = [for (final c in s.cells) if (!shown.contains(c)) c];
      if (hidden.isEmpty) continue;
      // Open the first hidden letter: the start of a word helps the most.
      return _reveal(hidden.first);
    }
    return null;
  }

  /// Opens every hidden letter of the first unsolved word; counts as one hint.
  List<String> revealWord() {
    final shown = visibleCells;
    for (final s in puzzle.slots) {
      if (state.solved.contains(s.word)) continue;
      final hidden = [for (final c in s.cells) if (!shown.contains(c)) c];
      if (hidden.isEmpty) continue;
      state.revealed.addAll(hidden);
      state.hintsUsed++;
      return hidden;
    }
    return const [];
  }

  /// Opens up to [count] random hidden letters; counts as one hint.
  List<String> revealRandom(int count, math.Random random) {
    final hidden = hiddenCells..shuffle(random);
    final opened = hidden.take(count).toList();
    if (opened.isEmpty) return opened;
    state.revealed.addAll(opened);
    state.hintsUsed++;
    return opened;
  }

  /// Opens a chosen cell; returns null when it is already visible.
  String? revealCell(String key) {
    if (!puzzle.cells.containsKey(key) || visibleCells.contains(key)) return null;
    return _reveal(key);
  }

  String _reveal(String key) {
    state.revealed.add(key);
    state.hintsUsed++;
    return key;
  }

  /// Words whose every letter became visible through hints count as found.
  List<String> collectCompletedByHints() {
    final shown = visibleCells;
    final done = <String>[];
    for (final s in puzzle.slots) {
      if (!state.solved.contains(s.word) && s.cells.every(shown.contains)) {
        state.solved.add(s.word);
        done.add(s.word);
      }
    }
    return done;
  }
}
