import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kelime_bul/src/board_theme.dart';
import 'package:kelime_bul/src/game_session.dart';
import 'package:kelime_bul/src/meta.dart';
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

    test('word hint opens the first unsolved word as one hint', () {
      session.guess('KALEM');
      final cells = session.revealWord();
      expect(cells, ['3,1', '3,2', '3,3'], reason: 'ELMA minus the shared E');
      expect(session.state.hintsUsed, 1);
      expect(session.collectCompletedByHints(), ['ELMA']);
    });

    test('rocket hint opens several hidden letters as one hint', () {
      final cells = session.revealRandom(4, math.Random(1));
      expect(cells.length, 4);
      expect(cells.toSet().length, 4);
      expect(session.state.hintsUsed, 1);
      expect(session.visibleCells, containsAll(cells));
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
      expect(p.completeLevel(0, 3, levelCount: 800), Economy.levelReward + Economy.perfectLevelBonus);
      expect(p.unlocked, 1);
      expect(p.completeLevel(0, 2, levelCount: 800), 0, reason: 'replays pay nothing');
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

    test('free hints are used before coins', () {
      final p = Progress()
        ..coins = 0
        ..freeHints = 1;
      expect(p.canPayHint(25), isTrue);
      expect(p.payHint(25), isTrue);
      expect(p.freeHints, 0);
      expect(p.payHint(25), isFalse);
    });

    test('daily quests count progress, pay once and reset the next day', () {
      var now = DateTime(2026, 12, 6, 10);
      final p = Progress()
        ..coins = 0
        ..clock = () => now;
      final quests = p.todaysQuests;
      expect(quests.length, 3);
      expect(quests.map((q) => q.kind).toSet().length, 3);
      expect(p.claimQuest(0), 0, reason: 'not done yet');
      // Do enough of everything to finish all three.
      for (var i = 0; i < 40; i++) {
        p.recordWord('KALEM');
        p.recordBonus();
      }
      for (var i = 0; i < 6; i++) {
        p.completeLevel(i, 3, levelCount: 800);
      }
      p.recordCombo(4);
      p.completeDaily(now);
      p.recordTimeAttack(words: 12, points: 200);
      final before = p.coins;
      var paid = 0;
      for (var i = 0; i < 3; i++) {
        expect(p.questDone(i), isTrue, reason: quests[i].title);
        paid += p.claimQuest(i);
        expect(p.claimQuest(i), 0, reason: 'only once');
      }
      expect(paid, quests.fold(0, (a, q) => a + q.reward));
      expect(p.claimQuestChest(), isTrue);
      expect(p.claimQuestChest(), isFalse);
      expect(p.coins, before + paid + questChestCoins);
      expect(p.freeHints, questChestHints);
      expect(p.questsCompleted, 3);
      now = DateTime(2026, 12, 7, 9);
      expect(p.questValue(QuestKind.words), 0, reason: 'new day, new quests');
      expect(p.questRewardsWaiting, 0);
      expect(p.allQuestsClaimed, isFalse);
    });

    test('quests are the same for everyone on a day and change between days', () {
      expect(questsFor(340).map((q) => q.title), questsFor(340).map((q) => q.title));
      final week = {for (var d = 340; d < 347; d++) questsFor(d).map((q) => q.title).join('|')};
      expect(week.length, greaterThan(3));
    });

    test('login calendar climbs daily and restarts after a missed day', () {
      var now = DateTime(2026, 12, 1, 8);
      final p = Progress()
        ..coins = 0
        ..clock = () => now;
      for (var day = 0; day < 7; day++) {
        now = DateTime(2026, 12, 1 + day, 8);
        expect(p.canClaimLogin, isTrue);
        expect(p.claimLogin(), loginRewards[day]);
        expect(p.claimLogin(), 0, reason: 'once a day');
      }
      expect(p.freeHints, loginFinalHints);
      now = DateTime(2026, 12, 8, 8);
      expect(p.claimLogin(), loginRewards[0], reason: 'a new week starts');
      now = DateTime(2026, 12, 10, 8);
      expect(p.claimLogin(), loginRewards[0], reason: 'missed a day');
      expect(p.coins, loginRewards.fold(0, (a, b) => a + b) + 2 * loginRewards[0]);
    });

    test('fortune wheel spins once a day and pays its prize', () {
      var now = DateTime(2026, 12, 6);
      final p = Progress()
        ..coins = 0
        ..clock = () => now;
      expect(p.canSpin, isTrue);
      final hint = wheelPrizes.indexWhere((w) => w.hints > 0);
      p.applySpin(hint);
      expect(p.canSpin, isFalse);
      expect(p.freeHints, wheelPrizes[hint].hints);
      now = DateTime(2026, 12, 7);
      expect(p.canSpin, isTrue);
      final counts = List.filled(wheelPrizes.length, 0);
      final r = math.Random(3);
      for (var i = 0; i < 5000; i++) {
        counts[pickWheelPrize(r)]++;
      }
      expect(counts.every((c) => c > 0), isTrue);
      final biggest = wheelPrizes.indexWhere((w) => w.coins == 100);
      expect(counts[biggest], lessThan(counts[0]), reason: 'the big prize is rare');
    });

    test('combos pay a growing, capped bonus', () {
      final p = Progress()..coins = 0;
      expect(p.recordCombo(1), 0);
      expect(p.recordCombo(2), 1);
      expect(p.recordCombo(4), 3);
      expect(p.recordCombo(20), Economy.comboMaxBonus);
      expect(p.bestCombo, 20);
    });

    test('time attack pays one gold per word up to the daily cap', () {
      final p = Progress()
        ..coins = 0
        ..clock = () => DateTime(2026, 12, 6);
      expect(p.recordTimeAttack(words: 25, points: 400), 25);
      expect(p.recordTimeAttack(words: 50, points: 300), timeAttackDailyCap - 25);
      expect(p.recordTimeAttack(words: 10, points: 100), 0);
      expect(p.timeBest, 400);
    });

    test('player levels pay a reward once each', () {
      final p = Progress()..coins = 0;
      expect(playerLevel(0), 1);
      expect(playerLevel(pointsForLevel(2)), 2);
      expect(playerLevel(pointsForLevel(10) - 1), 9);
      p.score = pointsForLevel(3);
      expect(p.claimLevelUps(), [2, 3]);
      expect(p.coins, levelUpReward(2) + levelUpReward(3));
      expect(p.claimLevelUps(), isEmpty);
      expect(titleFor(1), 'Çaylak');
      expect(titleFor(12), 'Gezgin');
      expect(titleFor(45), 'Kelime Sultanı');
    });

    test('themes are bought once and can be switched freely', () {
      final p = Progress()..coins = 500;
      final night = themeById('gece');
      final tulip = themeById('lale');
      expect(p.useTheme(tulip), isFalse, reason: 'too expensive');
      expect(p.useTheme(night), isTrue);
      expect(p.coins, 500 - night.price);
      expect(p.theme.id, 'gece');
      expect(p.useTheme(classicTheme), isTrue);
      expect(p.useTheme(night), isTrue);
      expect(p.coins, 500 - night.price, reason: 'owned themes are free to use again');
    });

    test('each stop quiz pays only once', () {
      final p = Progress()..coins = 0;
      expect(p.answerQuiz(3, true), quizReward);
      expect(p.answerQuiz(3, true), 0);
      expect(p.answerQuiz(4, false), 0);
      expect(p.answerQuiz(4, true), 0, reason: 'one try per stop');
      expect(p.quizCorrect, 1);
    });

    test('new fields survive JSON and old saves skip the intro', () {
      final p = Progress()
        ..clock = (() => DateTime(2026, 12, 6))
        ..freeHints = 2
        ..bestCombo = 5
        ..themeId = 'gece'
        ..remindersOn = true
        ..introSeen = true;
      p.ownedThemes.add('gece');
      p.recordWord('KALEM');
      p.claimLogin();
      p.answerQuiz(2, true);
      final copy = Progress();
      copy.clock = p.clock;
      copy.readJson(p.toJson());
      expect(copy.freeHints, 2, reason: 'login day 1 gives no hints');
      expect(copy.bestCombo, 5);
      expect(copy.theme.id, 'gece');
      expect(copy.remindersOn, isTrue);
      expect(copy.introSeen, isTrue);
      expect(copy.questValue(QuestKind.words), 1);
      expect(copy.loginStep, 1);
      expect(copy.quizAnswered, {2});
      final old = Progress()..readJson({'stars': {'0': 3}, 'tutorial': true});
      expect(old.introSeen, isTrue, reason: 'existing players skip the intro');
      expect(Progress().introSeen, isFalse);
    });

    test('rewarded ads are limited per day', () {
      var now = DateTime(2026, 12, 20, 10);
      final p = Progress()..clock = (() => now);
      final coins = p.coins;
      for (var i = 0; i < Economy.adsPerDay - 1; i++) {
        p.rewardAdCoins();
      }
      p.rewardAdHint();
      expect(p.adsLeft, 0);
      expect(p.coins, coins + Economy.adCoins * (Economy.adsPerDay - 1));
      expect(p.freeHints, 1);
      final copy = Progress()
        ..clock = p.clock
        ..readJson(p.toJson());
      expect(copy.adsLeft, 0);
      now = DateTime(2026, 12, 21, 9);
      expect(p.adsLeft, Economy.adsPerDay, reason: 'a new day starts the count again');
    });

    test('everything survives JSON', () {
      final p = Progress()
        ..completeLevel(4, 2, levelCount: 800)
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
