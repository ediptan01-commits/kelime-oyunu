import 'package:material_ui/material_ui.dart';

import '../achievements.dart';
import '../app_scope.dart';
import '../progress.dart';
import '../theme.dart';
import '../widgets/ad_banner.dart';

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final p = scope.progress;
    final unlocked = achievements.where((a) => a.done(p)).length;
    final stats = <(String, String)>[
      ('Bölüm', '${p.levelsCompleted}/${scope.content.levelCount}'),
      ('Yıldız', '${p.totalStars}'),
      ('Kelime', '${p.wordsFound}'),
      ('Bonus', '${p.bonusFound}'),
      ('En iyi seri', '${p.bestStreak} gün'),
      ('Puan', '${p.score}'),
    ];
    return Scaffold(
      bottomNavigationBar: const AdBanner(),
      backgroundColor: Palette.navy,
      appBar: AppBar(
        backgroundColor: Palette.navy,
        foregroundColor: Palette.gold,
        centerTitle: true,
        title: const Text('Başarılar', style: TextStyle(fontWeight: FontWeight.w900, color: Palette.gold)),
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: royalBox(),
          child: GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.6,
            children: [
              for (final (label, value) in stats)
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(value,
                      style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
                  Text(label, style: const TextStyle(color: Palette.gold, fontSize: 12, fontWeight: FontWeight.w700)),
                ]),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
          child: Text('Rozetler  $unlocked/${achievements.length}',
              style: const TextStyle(color: Palette.gold, fontWeight: FontWeight.w900, fontSize: 16)),
        ),
        for (final a in achievements) _tile(a, p),
      ]),
    );
  }

  Widget _tile(Achievement a, Progress p) {
    final done = a.done(p);
    final current = a.current(p);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: done ? const Color(0xff12406b) : const Color(0xff0d2643),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: done ? Palette.gold : const Color(0x33ffce66)),
      ),
      child: Row(children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? Palette.gold : const Color(0xff1d3a5c),
          ),
          child: Icon(a.icon, color: done ? Palette.ink : Colors.white38),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(a.title,
                style: TextStyle(
                    color: done ? Colors.white : Colors.white70, fontWeight: FontWeight.w900, fontSize: 15)),
            Text(a.detail, style: const TextStyle(color: Colors.white60, fontSize: 12)),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: current / a.target,
              minHeight: 5,
              borderRadius: BorderRadius.circular(4),
              color: done ? Palette.gold : Palette.blue,
              backgroundColor: Colors.white12,
            ),
          ]),
        ),
        const SizedBox(width: 10),
        Text(done ? '✓' : '$current/${a.target}',
            style: TextStyle(color: done ? Palette.gold : Colors.white54, fontWeight: FontWeight.w900)),
      ]),
    );
  }
}
