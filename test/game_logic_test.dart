import 'package:flutter_test/flutter_test.dart';
import 'package:kelime_bul/src/game_session.dart';
import 'package:kelime_bul/src/models.dart';
import 'package:kelime_bul/src/progress.dart';
import 'package:kelime_bul/src/turkish.dart';

Puzzle samplePuzzle() => Puzzle(
      letters: 'KALEM',
      slots: const [Slot('KALEM', 0, 0, false), Slot('ELMA', 3, 0, true), Slot('KEL', 0, 0, true)],
      cols: 5,
      rows: 4,
      bonusCount: 2,
    );

void main() {
  group('Turkish helpers', () {
    test('upper-cases dotted and dotless i correctly', () {
      expect(trUpper('ışık'), 'IŞIK');
      expect(trUpper('kitap'), 'KİTAP');
      expect(trUpper('çiğdem'), 'ÇİĞDEM');
    });
    test('canForm respects letter counts', () {
      expect(canForm('ELMA', 'KALEM'), isTrue);
      expect(canForm('MASA', 'KALEM'), isFalse);
      expect(canForm('KALE', 'KALEM'), isTrue);
      expect(canForm('ALLA', 'KALEM'), isFalse);
    });
  });

  group('GameSession', () {
    late GameSession session;
    setUp(() => session = GameSession(samplePuzzle(), PuzzleState(), {'KALEM', 'ELMA', 'KEL', 'KALE', 'MASA'}));

    test('classifies guesses', () {
      expect(session.guess('KA'), GuessResult.tooShort);
      expect(session.guess('ELMA'), GuessResult.found);
      expect(session.guess('ELMA'), GuessResult.alreadyFound);
      expect(session.guess('KALE'), GuessResult.bonus);
      expect(session.guess('KALE'), GuessResult.alreadyBonus);
      expect(session.guess('MASA'), GuessResult.notAWord, reason: 'needs letters not on the wheel');
      expect(session.guess('LAKM'), GuessResult.notAWord);
    });

    test('shows letters of found words and completes', () {
      session.guess('KALEM');
      expect(session.visibleCells, containsAll(['0,0', '4,0']));
      expect(session.isComplete, isFalse);
      session.guess('ELMA');
      session.guess('KEL');
      expect(session.isComplete, isTrue);
      expect(session.stars, 3);
    });

    test('letter hints open the next hidden letter and cost stars', () {
      session.guess('KALEM');
      final cell = session.revealLetter();
      expect(cell, '3,1', reason: 'first hidden letter of ELMA');
      expect(session.state.hintsUsed, 1);
      expect(session.stars, 2);
      expect(session.revealCell('3,1'), isNull, reason: 'already visible');
      expect(session.revealCell('9,9'), isNull, reason: 'not on the board');
    });

    test('a word fully opened by hints counts as found', () {
      session.guess('KALEM');
      session.revealCell('0,1');
      session.revealCell('0,2');
      expect(session.collectCompletedByHints(), ['KEL']);
      expect(session.state.solved, contains('KEL'));
      expect(session.stars, 2);
    });

    test('state survives a save and load round trip', () {
      session.guess('KALEM');
      session.guess('KALE');
      session.revealLetter();
      final copy = PuzzleState.fromJson(session.state.toJson());
      expect(copy.solved, session.state.solved);
      expect(copy.bonus, session.state.bonus);
      expect(copy.revealed, session.state.revealed);
      expect(copy.hintsUsed, 1);
    });
  });

  group('Progress', () {
    test('level rewards are paid once and unlock the next level', () {
      final p = Progress();
      final start = p.coins;
      expect(p.completeLevel(0, 3, levelCount: 288), Economy.levelReward + Economy.perfectLevelBonus);
      expect(p.unlocked, 1);
      expect(p.completeLevel(0, 2, levelCount: 288), 0, reason: 'replays pay nothing');
      expect(p.stars[0], 3, reason: 'best result is kept');
      expect(p.coins, start + Economy.levelReward + Economy.perfectLevelBonus);
      expect(p.perfectLevels, 1);
    });

    test('bonus jar pays out every ten bonus words', () {
      final p = Progress()..coins = 0;
      for (var i = 0; i < 9; i++) {
        expect(p.recordBonus(), isFalse);
      }
      expect(p.recordBonus(), isTrue);
      expect(p.coins, 10 * Economy.bonusWord + Economy.bonusJarReward);
      expect(p.bonusJar, 0);
    });

    test('spending fails without enough coins', () {
      final p = Progress()..coins = 10;
      expect(p.spend(25), isFalse);
      expect(p.coins, 10);
      expect(p.spend(10), isTrue);
      expect(p.coins, 0);
    });

    test('daily streak grows on consecutive days and resets after a gap', () {
      final p = Progress();
      final d1 = DateTime(2026, 12, 6);
      expect(p.completeDaily(d1), Economy.dailyReward);
      expect(p.completeDaily(d1), 0, reason: 'only once per day');
      final d2 = DateTime(2026, 12, 7);
      expect(p.streakOn(d2), 1);
      expect(p.completeDaily(d2), Economy.dailyReward + Economy.dailyStreakStep);
      expect(p.dailyStreak, 2);
      final d4 = DateTime(2026, 12, 9);
      expect(p.streakOn(d4), 0, reason: 'missed a day');
      p.completeDaily(d4);
      expect(p.dailyStreak, 1);
      expect(p.bestStreak, 2);
    });

    test('daily numbers count from 1 January 2026', () {
      expect(dailyNumber(DateTime(2026, 1, 1)), 1);
      expect(dailyNumber(DateTime(2026, 12, 6)), 340);
      expect(dayKey(DateTime(2026, 3, 9)), '2026-03-09');
    });

    test('postcards pay once', () {
      final p = Progress()..coins = 0;
      expect(p.collectPostcard(3), isTrue);
      expect(p.collectPostcard(3), isFalse);
      expect(p.coins, Economy.chapterReward);
    });

    test('everything survives JSON', () {
      final p = Progress()
        ..completeLevel(4, 2, levelCount: 288)
        ..collectPostcard(0)
        ..recordBonus();
      p.puzzle('L5').solved.add('KALEM');
      final json = p.toJson();
      expect(json['stars'], {'4': 2});
      expect(json['postcards'], [0]);
      expect((json['puzzles'] as Map).containsKey('L5'), isTrue);
      expect(json['coins'], p.coins);
    });
  });
}
