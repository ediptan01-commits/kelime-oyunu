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

const achievements = <Achievement>[
  Achievement('İlk Adım', 'İlk kelimeni bul', Icons.flag_rounded, 1, _words),
  Achievement('Kelime Avcısı', '100 kelime bul', Icons.search_rounded, 100, _words),
  Achievement('Söz Ustası', '500 kelime bul', Icons.auto_stories_rounded, 500, _words),
  Achievement('Hazine Arayıcı', '25 bonus kelime bul', Icons.diamond_rounded, 25, _bonus),
  Achievement('Sözlük Kurdu', '250 bonus kelime bul', Icons.menu_book_rounded, 250, _bonus),
  Achievement('Yola Çıkış', 'İlk bölümü tamamla', Icons.directions_walk_rounded, 1, _levels),
  Achievement('Gezgin', '50 bölüm tamamla', Icons.hiking_rounded, 50, _levels),
  Achievement('Kaşif', '150 bölüm tamamla', Icons.explore_rounded, 150, _levels),
  Achievement('İstanbul Efendisi', 'Tüm bölümleri tamamla', Icons.workspace_premium_rounded, 288, _levels),
  Achievement('İlk Kartpostal', 'Bir kartpostal kazan', Icons.photo_rounded, 1, _cards),
  Achievement('Koleksiyoncu', '9 kartpostal kazan', Icons.collections_rounded, 9, _cards),
  Achievement('Tam Albüm', '18 kartpostalın hepsini kazan', Icons.photo_album_rounded, 18, _cards),
  Achievement('Kusursuz', 'İpucusuz 10 bölüm bitir', Icons.star_rounded, 10, _perfect),
  Achievement('Yıldız Toplayıcı', '300 yıldız topla', Icons.stars_rounded, 300, _stars),
  Achievement('Alışkanlık', '3 gün üst üste günlük bulmaca çöz', Icons.local_fire_department_rounded, 3, _streak),
  Achievement('Kararlı', '7 gün üst üste günlük bulmaca çöz', Icons.whatshot_rounded, 7, _streak),
  Achievement('Efsane Seri', '30 gün üst üste günlük bulmaca çöz', Icons.emoji_events_rounded, 30, _streak),
];
