import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Things that count towards daily quests.
enum QuestKind { words, bonus, levels, perfect, combo, daily, timeAttack }

/// One daily quest: reach [target] of [kind] today.
class Quest {
  final QuestKind kind;
  final int target;
  final int reward;
  const Quest(this.kind, this.target, this.reward);

  String get title => switch (kind) {
        QuestKind.words => '$target kelime bul',
        QuestKind.bonus => '$target bonus kelime bul',
        QuestKind.levels => '$target bölüm bitir',
        QuestKind.perfect => '$target bölümü ipucusuz bitir',
        QuestKind.combo => '$target\'lü kombo yap',
        QuestKind.daily => 'Günlük bulmacayı çöz',
        QuestKind.timeAttack => 'Zamana karşı modda $target kelime bul',
      };

  IconData get icon => switch (kind) {
        QuestKind.words => Icons.search_rounded,
        QuestKind.bonus => Icons.diamond_rounded,
        QuestKind.levels => Icons.flag_rounded,
        QuestKind.perfect => Icons.star_rounded,
        QuestKind.combo => Icons.bolt_rounded,
        QuestKind.daily => Icons.calendar_today_rounded,
        QuestKind.timeAttack => Icons.timer_rounded,
      };
}

/// Every possible quest; three are picked for each day.
const _questOptions = <QuestKind, List<Quest>>{
  QuestKind.words: [Quest(QuestKind.words, 15, 20), Quest(QuestKind.words, 25, 30), Quest(QuestKind.words, 40, 45)],
  QuestKind.bonus: [Quest(QuestKind.bonus, 3, 20), Quest(QuestKind.bonus, 6, 30), Quest(QuestKind.bonus, 10, 45)],
  QuestKind.levels: [Quest(QuestKind.levels, 2, 20), Quest(QuestKind.levels, 4, 30), Quest(QuestKind.levels, 6, 45)],
  QuestKind.perfect: [Quest(QuestKind.perfect, 1, 20), Quest(QuestKind.perfect, 2, 30), Quest(QuestKind.perfect, 3, 40)],
  QuestKind.combo: [Quest(QuestKind.combo, 3, 25), Quest(QuestKind.combo, 4, 35)],
  QuestKind.daily: [Quest(QuestKind.daily, 1, 25)],
  QuestKind.timeAttack: [Quest(QuestKind.timeAttack, 8, 25), Quest(QuestKind.timeAttack, 12, 35)],
};

/// The three quests of a day; the same for everyone on the same day.
List<Quest> questsFor(int dayNumber) {
  final random = math.Random(dayNumber * 7919 + 17);
  final kinds = QuestKind.values.toList()..shuffle(random);
  // The first quest is always an easy "find words" or "finish levels" one.
  kinds.sort((a, b) => _rank(a).compareTo(_rank(b)));
  final picked = <Quest>[];
  for (final kind in kinds.take(2)) {
    final options = _questOptions[kind]!;
    picked.add(options[random.nextInt(options.length)]);
  }
  final rest = QuestKind.values.where((k) => !picked.any((q) => q.kind == k)).toList()..shuffle(random);
  final options = _questOptions[rest.first]!;
  picked.add(options[random.nextInt(options.length)]);
  return picked;
}

int _rank(QuestKind k) => k == QuestKind.words || k == QuestKind.levels ? 0 : 1;

/// Extra reward for finishing all three quests of a day.
const questChestCoins = 50;
const questChestHints = 1;

/// Daily login calendar: seven days, the last one is the big prize.
const loginRewards = [20, 30, 40, 50, 60, 80, 150];
const loginFinalHints = 2;

/// A slice of the fortune wheel.
class WheelPrize {
  final int coins;
  final int hints;
  final int weight;
  final Color color;
  const WheelPrize({this.coins = 0, this.hints = 0, required this.weight, required this.color});

  String get label => hints > 0 ? '$hints ipucu' : '$coins altın';
}

const wheelPrizes = [
  WheelPrize(coins: 10, weight: 20, color: Color(0xff1f6fb2)),
  WheelPrize(coins: 25, weight: 18, color: Color(0xffe0483e)),
  WheelPrize(hints: 1, weight: 14, color: Color(0xff16b04a)),
  WheelPrize(coins: 50, weight: 10, color: Color(0xffff9f1c)),
  WheelPrize(coins: 15, weight: 18, color: Color(0xff7b4fd6)),
  WheelPrize(hints: 2, weight: 7, color: Color(0xff0f9e9e)),
  WheelPrize(coins: 100, weight: 4, color: Color(0xffc2185b)),
  WheelPrize(coins: 20, weight: 9, color: Color(0xff3d8b3d)),
];

int pickWheelPrize(math.Random random) {
  final total = wheelPrizes.fold(0, (a, p) => a + p.weight);
  var roll = random.nextInt(total);
  for (var i = 0; i < wheelPrizes.length; i++) {
    roll -= wheelPrizes[i].weight;
    if (roll < 0) return i;
  }
  return 0;
}

/// Points needed to reach player level [level] (level 1 needs none).
int pointsForLevel(int level) => 150 * (level - 1) * level;

int playerLevel(int score) {
  var level = 1;
  while (score >= pointsForLevel(level + 1)) {
    level++;
  }
  return level;
}

/// Coins for reaching [level].
int levelUpReward(int level) => 20 + 5 * level;

const _titles = [
  (1, 'Çaylak'),
  (5, 'Meraklı'),
  (10, 'Gezgin'),
  (15, 'Kâşif'),
  (20, 'Rehber'),
  (25, 'Bilge'),
  (30, 'Kelime Ustası'),
  (40, 'Kelime Sultanı'),
];

String titleFor(int level) => _titles.lastWhere((t) => level >= t.$1).$2;

/// Time attack: length of a round and the most coins it can pay per day.
const timeAttackSeconds = 60;
const timeAttackBonusSeconds = 3;
const timeAttackDailyCap = 60;

/// Coins for answering a stop's "which province?" question correctly.
const quizReward = 20;

/// Provinces used as wrong answers in the stop quiz.
const quizProvinces = [
  'Adana', 'Ankara', 'Antalya', 'Artvin', 'Aydın', 'Balıkesir', 'Bolu', 'Bursa', 'Çanakkale', 'Denizli',
  'Diyarbakır', 'Edirne', 'Erzurum', 'Eskişehir', 'Gaziantep', 'Hatay', 'İstanbul', 'İzmir', 'Kars',
  'Kastamonu', 'Kayseri', 'Konya', 'Malatya', 'Mardin', 'Muğla', 'Nevşehir', 'Ordu', 'Rize', 'Samsun',
  'Sinop', 'Sivas', 'Şanlıurfa', 'Trabzon', 'Van', 'Yozgat', 'Zonguldak', 'Bitlis', 'Ağrı', 'Elazığ',
  'Burdur', 'Karabük', 'Kocaeli', 'Aksaray',
];

/// Three answer options for a stop, always in the same order for that stop.
List<String> quizOptions(int chapter, String city, List<String> alsoIn) {
  final random = math.Random(chapter * 31 + 7);
  final wrong = quizProvinces.where((p) => p != city && !alsoIn.contains(p)).toList()..shuffle(random);
  return [city, wrong[0], wrong[1]]..shuffle(random);
}
