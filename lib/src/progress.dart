import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game_session.dart';

/// Coin prices and rewards in one place so the economy is easy to tune.
abstract final class Economy {
  static const startCoins = 150;
  static const letterHint = 25;
  static const targetHint = 45;
  static const bonusWord = 1;
  static const bonusJarSize = 10;
  static const bonusJarReward = 25;
  static const levelReward = 10;
  static const perfectLevelBonus = 5;
  static const chapterReward = 50;
  static const dailyReward = 30;
  static const dailyStreakStep = 5;
  static const dailyStreakCap = 10;
  static const scorePerWord = 10;
  static const scorePerLetter = 5;
}

/// The local calendar day as "yyyy-mm-dd".
String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Day number of the daily puzzle; day 1 is 1 January 2026.
int dailyNumber(DateTime d) =>
    DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(2026, 1, 1)).inDays + 1;

/// Everything the player has earned, saved on the device only.
class Progress extends ChangeNotifier {
  static const _key = 'v2_state';
  final SharedPreferences? _prefs;

  int coins = Economy.startCoins;
  int score = 0;
  int unlocked = 0; // highest level index the player may open
  final Map<int, int> stars = {};
  final Map<String, PuzzleState> puzzles = {};
  bool soundOn = true;
  bool hapticsOn = true;
  bool tutorialDone = false;
  int wordsFound = 0;
  int bonusFound = 0;
  int bonusJar = 0;
  int perfectLevels = 0;
  int hintsBought = 0;
  int dailyStreak = 0;
  int bestStreak = 0;
  int dailyDone = 0;
  String lastDaily = '';
  final Set<int> postcards = {};

  Progress([this._prefs]);

  static Progress load(SharedPreferences prefs) {
    final p = Progress(prefs);
    final raw = prefs.getString(_key);
    if (raw != null) {
      try {
        p._read(jsonDecode(raw) as Map<String, dynamic>);
        return p;
      } catch (_) {
        // Corrupt data: fall through and start clean, keeping old coins.
      }
    }
    // First start of this version: keep coins, score and sound from 1.x.
    p.coins = prefs.getInt('coins') ?? Economy.startCoins;
    p.score = prefs.getInt('score') ?? 0;
    p.soundOn = prefs.getBool('soundEnabled') ?? true;
    p.tutorialDone = prefs.containsKey('level');
    p.save();
    return p;
  }

  void _read(Map<String, dynamic> j) {
    coins = j['coins'] as int? ?? coins;
    score = j['score'] as int? ?? 0;
    unlocked = j['unlocked'] as int? ?? 0;
    stars
      ..clear()
      ..addAll((j['stars'] as Map<String, dynamic>? ?? {}).map((k, v) => MapEntry(int.parse(k), v as int)));
    puzzles
      ..clear()
      ..addAll((j['puzzles'] as Map<String, dynamic>? ?? {})
          .map((k, v) => MapEntry(k, PuzzleState.fromJson(v as Map<String, dynamic>))));
    soundOn = j['sound'] as bool? ?? true;
    hapticsOn = j['haptics'] as bool? ?? true;
    tutorialDone = j['tutorial'] as bool? ?? false;
    wordsFound = j['words'] as int? ?? 0;
    bonusFound = j['bonus'] as int? ?? 0;
    bonusJar = j['jar'] as int? ?? 0;
    perfectLevels = j['perfect'] as int? ?? 0;
    hintsBought = j['hints'] as int? ?? 0;
    dailyStreak = j['streak'] as int? ?? 0;
    bestStreak = j['bestStreak'] as int? ?? 0;
    dailyDone = j['dailyDone'] as int? ?? 0;
    lastDaily = j['lastDaily'] as String? ?? '';
    postcards
      ..clear()
      ..addAll((j['postcards'] as List? ?? const []).cast<int>());
  }

  Map<String, dynamic> toJson() => {
        'coins': coins,
        'score': score,
        'unlocked': unlocked,
        'stars': stars.map((k, v) => MapEntry('$k', v)),
        'puzzles': puzzles.map((k, v) => MapEntry(k, v.toJson())),
        'sound': soundOn,
        'haptics': hapticsOn,
        'tutorial': tutorialDone,
        'words': wordsFound,
        'bonus': bonusFound,
        'jar': bonusJar,
        'perfect': perfectLevels,
        'hints': hintsBought,
        'streak': dailyStreak,
        'bestStreak': bestStreak,
        'dailyDone': dailyDone,
        'lastDaily': lastDaily,
        'postcards': postcards.toList(),
      };

  void save() {
    _prefs?.setString(_key, jsonEncode(toJson()));
    notifyListeners();
  }

  static String levelKey(int level) => 'L$level';
  static String dailyKey(DateTime day) => 'D${dayKey(day)}';

  PuzzleState puzzle(String key) => puzzles.putIfAbsent(key, PuzzleState.new);

  int get totalStars => stars.values.fold(0, (a, b) => a + b);
  int get levelsCompleted => stars.length;
  bool isDailyDone(DateTime day) => lastDaily == dayKey(day);

  /// Current streak, which is broken when yesterday's puzzle was missed.
  int streakOn(DateTime today) {
    if (lastDaily.isEmpty) return 0;
    final yesterday = dayKey(today.subtract(const Duration(days: 1)));
    return (lastDaily == dayKey(today) || lastDaily == yesterday) ? dailyStreak : 0;
  }

  bool spend(int amount) {
    if (coins < amount) return false;
    coins -= amount;
    hintsBought++;
    save();
    return true;
  }

  void recordWord(String word) {
    wordsFound++;
    score += Economy.scorePerWord + Economy.scorePerLetter * word.length;
  }

  /// Returns true when the jar filled up and paid out.
  bool recordBonus() {
    bonusFound++;
    coins += Economy.bonusWord;
    bonusJar++;
    if (bonusJar >= Economy.bonusJarSize) {
      bonusJar = 0;
      coins += Economy.bonusJarReward;
      return true;
    }
    return false;
  }

  /// Records a finished level and returns the coins awarded (0 on replays).
  int completeLevel(int level, int earnedStars, {required int levelCount}) {
    final first = !stars.containsKey(level);
    final before = stars[level] ?? 0;
    if (earnedStars > before) stars[level] = earnedStars;
    if (level + 1 > unlocked) unlocked = (level + 1).clamp(0, levelCount - 1);
    puzzles.remove(levelKey(level));
    var reward = 0;
    if (first) {
      reward = Economy.levelReward + (earnedStars == 3 ? Economy.perfectLevelBonus : 0);
      if (earnedStars == 3) perfectLevels++;
    }
    coins += reward;
    return reward;
  }

  /// Unlocks a postcard; returns true only the first time.
  bool collectPostcard(int chapter) {
    if (!postcards.add(chapter)) return false;
    coins += Economy.chapterReward;
    return true;
  }

  /// Records today's daily puzzle and returns the coins awarded.
  int completeDaily(DateTime today) {
    if (isDailyDone(today)) return 0;
    dailyStreak = streakOn(today) + 1;
    if (dailyStreak > bestStreak) bestStreak = dailyStreak;
    lastDaily = dayKey(today);
    dailyDone++;
    // Old daily puzzles are no longer playable; drop their saved state.
    puzzles.removeWhere((k, _) => k.startsWith('D') && k != dailyKey(today));
    final reward = Economy.dailyReward +
        Economy.dailyStreakStep * (dailyStreak.clamp(1, Economy.dailyStreakCap) - 1);
    coins += reward;
    return reward;
  }

  void reset() {
    final keepSound = soundOn, keepHaptics = hapticsOn;
    _read(const {});
    coins = Economy.startCoins;
    soundOn = keepSound;
    hapticsOn = keepHaptics;
    tutorialDone = true;
    save();
  }
}
