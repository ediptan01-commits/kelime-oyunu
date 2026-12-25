import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'board_theme.dart';
import 'game_session.dart';
import 'meta.dart';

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
  static const wordHint = 80;
  static const rocketHint = 60;
  static const rocketLetters = 4;
  static const comboWindowSeconds = 10;
  static const comboMaxBonus = 5;
  static const adCoins = 30; // gold for watching an optional ad
  static const adsPerDay = 10;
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

  // Daily quests
  String questDay = '';
  final Map<String, int> questCounts = {};
  final Set<int> questsClaimed = {};
  bool questChestClaimed = false;
  int questsCompleted = 0;
  // Login calendar
  String loginDay = '';
  int loginStep = 0; // days claimed in the current 7-day cycle
  // Fortune wheel and free hints
  String spinDay = '';
  int freeHints = 0;
  // Combo, time attack, stop quiz
  int bestCombo = 0;
  int timeBest = 0;
  String timeDay = '';
  int timeEarned = 0;
  final Set<int> quizAnswered = {};
  int quizCorrect = 0;
  // Player level, shop, first start and reminders
  int rewardedLevel = 1;
  final Set<String> ownedThemes = {'klasik'};
  String themeId = 'klasik';
  bool introSeen = false;
  bool remindersOn = false;
  bool reminderAsked = false;
  // Optional rewarded ads watched today
  String adDay = '';
  int adsToday = 0;

  /// The clock, replaceable in tests.
  DateTime Function() clock = DateTime.now;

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
    p.introSeen = p.tutorialDone;
    p.save();
    return p;
  }

  /// Loads saved state; used by [load] and by tests.
  @visibleForTesting
  void readJson(Map<String, dynamic> j) => _read(j);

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
    questDay = j['questDay'] as String? ?? '';
    questCounts
      ..clear()
      ..addAll((j['questCounts'] as Map<String, dynamic>? ?? {}).map((k, v) => MapEntry(k, v as int)));
    questsClaimed
      ..clear()
      ..addAll((j['questsClaimed'] as List? ?? const []).cast<int>());
    questChestClaimed = j['questChest'] as bool? ?? false;
    questsCompleted = j['questsDone'] as int? ?? 0;
    loginDay = j['loginDay'] as String? ?? '';
    loginStep = j['loginStep'] as int? ?? 0;
    spinDay = j['spinDay'] as String? ?? '';
    freeHints = j['freeHints'] as int? ?? 0;
    bestCombo = j['bestCombo'] as int? ?? 0;
    timeBest = j['timeBest'] as int? ?? 0;
    timeDay = j['timeDay'] as String? ?? '';
    timeEarned = j['timeEarned'] as int? ?? 0;
    quizAnswered
      ..clear()
      ..addAll((j['quizAnswered'] as List? ?? const []).cast<int>());
    quizCorrect = j['quizCorrect'] as int? ?? 0;
    rewardedLevel = j['rewardedLevel'] as int? ?? playerLevel(score);
    ownedThemes
      ..clear()
      ..add('klasik')
      ..addAll((j['themes'] as List? ?? const []).cast<String>());
    themeId = j['theme'] as String? ?? 'klasik';
    // Players who already played before the intro existed skip it.
    introSeen = j['intro'] as bool? ?? (tutorialDone || stars.isNotEmpty);
    remindersOn = j['reminders'] as bool? ?? false;
    reminderAsked = j['reminderAsked'] as bool? ?? false;
    adDay = j['adDay'] as String? ?? '';
    adsToday = j['adsToday'] as int? ?? 0;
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
        'questDay': questDay,
        'questCounts': questCounts,
        'questsClaimed': questsClaimed.toList(),
        'questChest': questChestClaimed,
        'questsDone': questsCompleted,
        'loginDay': loginDay,
        'loginStep': loginStep,
        'spinDay': spinDay,
        'freeHints': freeHints,
        'bestCombo': bestCombo,
        'timeBest': timeBest,
        'timeDay': timeDay,
        'timeEarned': timeEarned,
        'quizAnswered': quizAnswered.toList(),
        'quizCorrect': quizCorrect,
        'rewardedLevel': rewardedLevel,
        'themes': ownedThemes.toList(),
        'theme': themeId,
        'intro': introSeen,
        'reminders': remindersOn,
        'reminderAsked': reminderAsked,
        'adDay': adDay,
        'adsToday': adsToday,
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

  /// Pays for a hint with a free hint when there is one, else with coins.
  bool payHint(int price) {
    if (freeHints > 0) {
      freeHints--;
      hintsBought++;
      save();
      return true;
    }
    return spend(price);
  }

  bool canPayHint(int price) => freeHints > 0 || coins >= price;

  /// Rewarded ads left today; the count starts again every day.
  int get adsLeft => Economy.adsPerDay - (adDay == _today ? adsToday : 0);

  void _countAd() {
    if (adDay != _today) {
      adDay = _today;
      adsToday = 0;
    }
    adsToday++;
  }

  /// Reward for an ad watched from the shop.
  void rewardAdCoins() {
    _countAd();
    coins += Economy.adCoins;
    save();
  }

  /// Reward for an ad watched when a hint was too expensive.
  void rewardAdHint() {
    _countAd();
    freeHints++;
    save();
  }

  void recordWord(String word) {
    wordsFound++;
    score += Economy.scorePerWord + Economy.scorePerLetter * word.length;
    bumpQuest(QuestKind.words);
  }

  // ------------------------------------------------------------ daily quests
  String get _today => dayKey(clock());

  void _rollQuestDay() {
    final today = _today;
    if (questDay == today) return;
    questDay = today;
    questCounts.clear();
    questsClaimed.clear();
    questChestClaimed = false;
  }

  List<Quest> get todaysQuests => questsFor(dailyNumber(clock()));

  void bumpQuest(QuestKind kind, [int amount = 1]) {
    _rollQuestDay();
    questCounts[kind.name] = (questCounts[kind.name] ?? 0) + amount;
  }

  void _maxQuest(QuestKind kind, int value) {
    _rollQuestDay();
    if (value > (questCounts[kind.name] ?? 0)) questCounts[kind.name] = value;
  }

  int questValue(QuestKind kind) => questDay == _today ? questCounts[kind.name] ?? 0 : 0;
  bool questClaimed(int i) => questDay == _today && questsClaimed.contains(i);
  bool questDone(int i) => questValue(todaysQuests[i].kind) >= todaysQuests[i].target;
  bool get chestClaimed => questDay == _today && questChestClaimed;
  bool get allQuestsClaimed => [for (var i = 0; i < 3; i++) questClaimed(i)].every((c) => c);

  /// Number of finished but unclaimed rewards, for the badge on the home screen.
  int get questRewardsWaiting {
    var n = 0;
    for (var i = 0; i < 3; i++) {
      if (questDone(i) && !questClaimed(i)) n++;
    }
    if (allQuestsClaimed && !chestClaimed) n++;
    return n;
  }

  /// Claims quest [i]; returns the coins paid, or 0 when not possible.
  int claimQuest(int i) {
    _rollQuestDay();
    if (!questDone(i) || questsClaimed.contains(i)) return 0;
    questsClaimed.add(i);
    questsCompleted++;
    final reward = todaysQuests[i].reward;
    coins += reward;
    save();
    return reward;
  }

  bool claimQuestChest() {
    _rollQuestDay();
    if (!allQuestsClaimed || questChestClaimed) return false;
    questChestClaimed = true;
    coins += questChestCoins;
    freeHints += questChestHints;
    save();
    return true;
  }

  // ------------------------------------------------------------ login calendar
  bool get canClaimLogin => loginDay != _today;

  /// The calendar day (0..6) that the next claim pays for.
  int get loginNextStep {
    final yesterday = dayKey(clock().subtract(const Duration(days: 1)));
    if (loginDay == _today) return loginStep - 1;
    return loginDay == yesterday && loginStep < loginRewards.length ? loginStep : 0;
  }

  /// Claims today's login reward; returns the coins, or 0 if already claimed.
  int claimLogin() {
    if (!canClaimLogin) return 0;
    final step = loginNextStep;
    loginStep = step + 1;
    loginDay = _today;
    final reward = loginRewards[step];
    coins += reward;
    if (step == loginRewards.length - 1) freeHints += loginFinalHints;
    save();
    return reward;
  }

  // ------------------------------------------------------------ fortune wheel
  bool get canSpin => spinDay != _today;

  /// Records a spin that landed on [prize].
  void applySpin(int prize) {
    final p = wheelPrizes[prize];
    spinDay = _today;
    coins += p.coins;
    freeHints += p.hints;
    save();
  }

  // ------------------------------------------------------------ combo
  /// Records a combo of [count] answers in a row; returns the bonus coins.
  int recordCombo(int count) {
    if (count < 2) return 0;
    if (count > bestCombo) bestCombo = count;
    _maxQuest(QuestKind.combo, count);
    final bonus = (count - 1).clamp(1, Economy.comboMaxBonus);
    coins += bonus;
    return bonus;
  }

  // ------------------------------------------------------------ time attack
  int get timeEarnedToday => timeDay == _today ? timeEarned : 0;

  /// Records a time attack round and returns the coins paid.
  int recordTimeAttack({required int words, required int points}) {
    if (timeDay != _today) {
      timeDay = _today;
      timeEarned = 0;
    }
    if (points > timeBest) timeBest = points;
    bumpQuest(QuestKind.timeAttack, words);
    final reward = words.clamp(0, timeAttackDailyCap - timeEarned);
    timeEarned += reward;
    coins += reward;
    save();
    return reward;
  }

  // ------------------------------------------------------------ stop quiz
  /// Records the answer to a stop's quiz; returns the coins paid.
  int answerQuiz(int chapter, bool correct) {
    if (!quizAnswered.add(chapter)) return 0;
    if (!correct) {
      save();
      return 0;
    }
    quizCorrect++;
    coins += quizReward;
    save();
    return quizReward;
  }

  // ------------------------------------------------------------ player level
  int get level => playerLevel(score);
  String get title => titleFor(level);

  /// Pays for every player level reached since the last call.
  List<int> claimLevelUps() {
    final reached = <int>[];
    while (rewardedLevel < level) {
      rewardedLevel++;
      coins += levelUpReward(rewardedLevel);
      reached.add(rewardedLevel);
    }
    if (reached.isNotEmpty) save();
    return reached;
  }

  // ------------------------------------------------------------ shop
  BoardTheme get theme => themeById(themeId);

  /// Buys a theme if needed and selects it; false when the player cannot pay.
  bool useTheme(BoardTheme t) {
    if (!ownedThemes.contains(t.id)) {
      if (coins < t.price) return false;
      coins -= t.price;
      ownedThemes.add(t.id);
    }
    themeId = t.id;
    save();
    return true;
  }

  /// Returns true when the jar filled up and paid out.
  bool recordBonus() {
    bumpQuest(QuestKind.bonus);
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
    bumpQuest(QuestKind.levels);
    if (earnedStars == 3) bumpQuest(QuestKind.perfect);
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
    bumpQuest(QuestKind.daily);
    // Old daily puzzles are no longer playable; drop their saved state.
    puzzles.removeWhere((k, _) => k.startsWith('D') && k != dailyKey(today));
    final reward = Economy.dailyReward +
        Economy.dailyStreakStep * (dailyStreak.clamp(1, Economy.dailyStreakCap) - 1);
    coins += reward;
    return reward;
  }

  void reset() {
    final keepSound = soundOn, keepHaptics = hapticsOn, keepReminders = remindersOn;
    _read(const {});
    coins = Economy.startCoins;
    soundOn = keepSound;
    hapticsOn = keepHaptics;
    remindersOn = keepReminders;
    reminderAsked = true;
    tutorialDone = true;
    introSeen = true;
    rewardedLevel = 1;
    save();
  }
}
