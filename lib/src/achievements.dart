import 'package:material_ui/material_ui.dart';

import 'progress.dart';

class Achievement {
  final String title;
  final String detail;
  final IconData icon;
  final int target;
  final int Function(Progress p) value;
  const Achievement(this.title, this.detail, this.icon, this.target, this.value);

  int current(Progress p) => value(p).clamp(0, target);
  bool done(Progress p) => value(p) >= target;
}

int _words(Progress p) => p.wordsFound;
int _bonus(Progress p) => p.bonusFound;
int _levels(Progress p) => p.levelsCompleted;
int _cards(Progress p) => p.postcards.length;
int _streak(Progress p) => p.bestStreak;
int _perfect(Progress p) => p.perfectLevels;
int _stars(Progress p) => p.totalStars;
int _quests(Progress p) => p.questsCompleted;
int _combo(Progress p) => p.bestCombo;
int _quiz(Progress p) => p.quizCorrect;
int _time(Progress p) => p.timeBest;
int _level(Progress p) => p.level;
int _themes(Progress p) => p.ownedThemes.length - 1;

const achievements = <Achievement>[
  Achievement('İlk Adım', 'İlk kelimeni bul', Icons.flag_rounded, 1, _words),
  Achievement('Kelime Avcısı', '100 kelime bul', Icons.search_rounded, 100, _words),
  Achievement('Söz Ustası', '500 kelime bul', Icons.auto_stories_rounded, 500, _words),
  Achievement('Hazine Arayıcı', '25 bonus kelime bul', Icons.diamond_rounded, 25, _bonus),
  Achievement('Sözlük Kurdu', '250 bonus kelime bul', Icons.menu_book_rounded, 250, _bonus),
  Achievement('Yola Çıkış', 'İlk bölümü tamamla', Icons.directions_walk_rounded, 1, _levels),
  Achievement('Gezgin', '50 bölüm tamamla', Icons.hiking_rounded, 50, _levels),
  Achievement('Kaşif', '150 bölüm tamamla', Icons.explore_rounded, 150, _levels),
  Achievement('Usta Gezgin', '400 bölüm tamamla', Icons.terrain_rounded, 400, _levels),
  Achievement('Türkiye Turu', 'Tüm 800 bölümü tamamla', Icons.workspace_premium_rounded, 800, _levels),
  Achievement('İlk Kartpostal', 'Bir kartpostal kazan', Icons.photo_rounded, 1, _cards),
  Achievement('Koleksiyoncu', '10 kartpostal kazan', Icons.collections_rounded, 10, _cards),
  Achievement('Yarı Yol', '25 kartpostal kazan', Icons.collections_bookmark_rounded, 25, _cards),
  Achievement('Tam Albüm', '50 kartpostalın hepsini kazan', Icons.photo_album_rounded, 50, _cards),
  Achievement('Kusursuz', 'İpucusuz 10 bölüm bitir', Icons.star_rounded, 10, _perfect),
  Achievement('Yıldız Toplayıcı', '300 yıldız topla', Icons.stars_rounded, 300, _stars),
  Achievement('Yıldız Yağmuru', '1500 yıldız topla', Icons.auto_awesome_rounded, 1500, _stars),
  Achievement('Alışkanlık', '3 gün üst üste günlük bulmaca çöz', Icons.local_fire_department_rounded, 3, _streak),
  Achievement('Kararlı', '7 gün üst üste günlük bulmaca çöz', Icons.whatshot_rounded, 7, _streak),
  Achievement('Efsane Seri', '30 gün üst üste günlük bulmaca çöz', Icons.emoji_events_rounded, 30, _streak),
  Achievement('Görev Avcısı', '10 günlük görev tamamla', Icons.task_alt_rounded, 10, _quests),
  Achievement('Görev Ustası', '60 günlük görev tamamla', Icons.military_tech_rounded, 60, _quests),
  Achievement('Kombo', '3\'lü kombo yap', Icons.bolt_rounded, 3, _combo),
  Achievement('Kombo Ustası', '6\'lı kombo yap', Icons.flash_on_rounded, 6, _combo),
  Achievement('Coğrafya Meraklısı', '5 durak sorusunu doğru bil', Icons.quiz_rounded, 5, _quiz),
  Achievement('Coğrafya Bilgini', '25 durak sorusunu doğru bil', Icons.public_rounded, 25, _quiz),
  Achievement('Hızlı Parmaklar', 'Zamana karşı modda 300 puan yap', Icons.timer_rounded, 300, _time),
  Achievement('Şimşek', 'Zamana karşı modda 800 puan yap', Icons.speed_rounded, 800, _time),
  Achievement('Gezgin Unvanı', '10. seviyeye ulaş', Icons.workspace_premium_rounded, 10, _level),
  Achievement('Kelime Ustası', '30. seviyeye ulaş', Icons.school_rounded, 30, _level),
  Achievement('Stil Sahibi', 'Mağazadan bir tema al', Icons.palette_rounded, 1, _themes),
];
