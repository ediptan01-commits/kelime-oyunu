import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../meta.dart';
import '../progress.dart';
import '../reminders.dart';
import '../theme.dart';
import '../widgets/ad_banner.dart';
import '../widgets/dialogs.dart';
import 'achievements_screen.dart';
import 'album_screen.dart';
import 'chapters_screen.dart';
import 'game_screen.dart';
import 'map_screen.dart';
import 'rewards.dart';
import 'shop_screen.dart';
import 'spin_screen.dart';
import 'time_attack_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  /// The login calendar opens by itself once per app start.
  static bool calendarShown = false;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final progress = AppScope.of(context).progress;
      Reminders.instance.reschedule(progress);
      if (!HomeScreen.calendarShown && progress.canClaimLogin) {
        HomeScreen.calendarShown = true;
        showLoginCalendar(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: scope.progress,
      builder: (context, _) {
        final content = scope.content;
        final progress = scope.progress;
        final level = progress.unlocked.clamp(0, content.levelCount - 1);
        final chapterIndex = content.chapterOf(level);
        final chapter = content.chapters[chapterIndex];
        final inChapter = content.levelInChapter(level);
        final allDone = progress.levelsCompleted >= content.levelCount;
        return Scaffold(
          bottomNavigationBar: const AdBanner(),
          body: PhotoBackground(
            photo: chapter.photo,
            darken: .45,
            child: SafeArea(
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                  child: LayoutBuilder(
                    builder: (context, box) => Row(children: [
                      _LevelChip(progress: progress),
                      if (box.maxWidth >= 360) ...[
                        const SizedBox(width: 8),
                        _StatChip(icon: Icons.star_rounded, text: '${progress.totalStars}'),
                      ],
                      const Spacer(),
                      CoinChip(progress.coins),
                      const SizedBox(width: 8),
                      RoundButton(
                        icon: Icons.settings_rounded,
                        tooltip: 'Ayarlar',
                        size: 40,
                        onTap: () => showSettings(context),
                      ),
                    ]),
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) => SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: box.maxHeight),
                        child: Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                          const SizedBox(height: 4),
                          const Logo(),
                          const SizedBox(height: 12),
                          _ChapterCard(
                            name: chapter.name,
                            detail: allDone
                                ? 'Tüm bölümler tamamlandı!'
                                : 'Bölüm ${level + 1} · ${inChapter + 1}/${content.levelsPerChapter}',
                            progress: inChapter / content.levelsPerChapter,
                            onTap: () => _open(context, const ChaptersScreen()),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 18),
                            child: _PlayButton(
                              label: allDone ? 'Bölümler' : 'Oyna',
                              sublabel: allDone ? null : 'Bölüm ${level + 1}',
                              onTap: () => allDone
                                  ? _open(context, const ChaptersScreen())
                                  : _open(context, GameScreen.level(level)),
                            ),
                          ),
                          _DailyCard(onTap: () => _openDaily(context)),
                          const SizedBox(height: 12),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 28),
                            child: Row(children: [
                              _Feature(
                                icon: Icons.task_alt_rounded,
                                label: 'Görevler',
                                badge: progress.questRewardsWaiting > 0 ? '${progress.questRewardsWaiting}' : null,
                                onTap: () => showQuests(context),
                              ),
                              const SizedBox(width: 10),
                              _Feature(
                                icon: Icons.casino_rounded,
                                label: 'Şans Çarkı',
                                badge: progress.canSpin ? '!' : null,
                                onTap: () => _open(context, const SpinScreen()),
                              ),
                              const SizedBox(width: 10),
                              _Feature(
                                icon: Icons.timer_rounded,
                                label: 'Zamana Karşı',
                                onTap: () => _open(context, const TimeAttackScreen()),
                              ),
                            ]),
                          ),
                          const SizedBox(height: 12),
                        ]),
                      ),
                    ),
                  ),
                ),
                Container(
                  margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  decoration: royalBox(),
                  child: Row(children: [
                    _NavItem(Icons.grid_view_rounded, 'Bölümler', () => _open(context, const ChaptersScreen())),
                    _NavItem(Icons.map_rounded, 'Harita', () => _open(context, const MapScreen())),
                    _NavItem(Icons.photo_album_rounded, 'Albüm', () => _open(context, const AlbumScreen())),
                    _NavItem(Icons.emoji_events_rounded, 'Başarılar',
                        () => _open(context, const AchievementsScreen())),
                    _NavItem(Icons.storefront_rounded, 'Mağaza', () => _open(context, const ShopScreen())),
                  ]),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }

  static void _open(BuildContext context, Widget screen) {
    AppScope.of(context).feedback.play('button');
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  static Future<void> _openDaily(BuildContext context) async {
    final scope = AppScope.of(context);
    final today = DateTime.now();
    if (scope.progress.isDailyDone(today)) {
      scope.feedback.play('button');
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Bugünün bulmacasını çözdün. Yeni bulmaca gece yarısı açılır!'),
      ));
      return;
    }
    scope.feedback.play('button');
    final solved = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => GameScreen.daily(today)));
    if (solved != true || !context.mounted) return;
    final progress = scope.progress;
    if (!progress.reminderAsked) {
      progress.reminderAsked = true;
      progress.save();
      final yes = await askReminders(context);
      if (yes) await enableReminders(progress);
    } else {
      await Reminders.instance.reschedule(progress);
    }
  }
}

/// "Shall I remind you tomorrow?" asked once, after the first daily puzzle.
Future<bool> askReminders(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.notifications_active_rounded, color: Palette.goldDeep, size: 40),
      title: const Text('Yarın hatırlatayım mı?'),
      content: const Text(
          'Her akşam ${Reminders.hour}:${Reminders.minute}\'da yeni günlük bulmacayı ve serini hatırlatan bir bildirim gönderebilirim. '
          'İstediğin zaman Ayarlar\'dan kapatabilirsin.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hayır')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Evet, hatırlat')),
      ],
    ),
  );
  return result ?? false;
}

Future<void> enableReminders(Progress progress) async {
  await Reminders.instance.requestPermission();
  progress.remindersOn = true;
  progress.save();
  await Reminders.instance.reschedule(progress);
}

/// Player level, title and progress to the next level.
class _LevelChip extends StatelessWidget {
  final Progress progress;
  const _LevelChip({required this.progress});

  @override
  Widget build(BuildContext context) {
    final level = progress.level;
    final from = pointsForLevel(level), to = pointsForLevel(level + 1);
    return Tooltip(
      message: 'Seviye $level · ${progress.title} · ${progress.score}/$to puan',
      child: Container(
        padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
        decoration: royalBox(radius: 18),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [Color(0xffffefae), Color(0xffffad26)]),
            ),
            child: Text('$level',
                style: const TextStyle(color: Palette.ink, fontWeight: FontWeight.w900, fontSize: 14)),
          ),
          const SizedBox(width: 6),
          Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(progress.title,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
            const SizedBox(height: 3),
            SizedBox(
              width: 58,
              child: LinearProgressIndicator(
                value: ((progress.score - from) / (to - from)).clamp(0.0, 1.0),
                minHeight: 4,
                borderRadius: BorderRadius.circular(3),
                color: Palette.gold,
                backgroundColor: const Color(0xff31577c),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

/// A shortcut tile on the home screen with an optional red badge.
class _Feature extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? badge;
  final VoidCallback onTap;
  const _Feature({required this.icon, required this.label, required this.onTap, this.badge});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Stack(clipBehavior: Clip.none, children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Ink(
              height: 72,
              width: double.infinity,
              decoration: royalBox(radius: 16),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(icon, color: Palette.gold, size: 28),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label,
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                ),
              ]),
            ),
          ),
        ),
        if (badge != null)
          Positioned(
            right: -4,
            top: -6,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: Palette.red,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: Text(badge!,
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900)),
              ),
            ),
          ),
      ]),
    );
  }
}

class Logo extends StatelessWidget {
  const Logo({super.key});

  @override
  Widget build(BuildContext context) {
    const tiles = [('K', 0.0, -50.0), ('E', -50.0, 0.0), ('L', 50.0, 0.0), ('İ', 0.0, 50.0)];
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        width: 170,
        height: 160,
        child: Stack(alignment: Alignment.center, children: [
          Container(
            width: 132,
            height: 132,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Palette.gold, width: 5),
              boxShadow: const [BoxShadow(color: Color(0x66ffc76a), blurRadius: 22)],
            ),
          ),
          for (final (letter, dx, dy) in tiles)
            Transform.translate(
              offset: Offset(dx, dy),
              child: Container(
                width: 58,
                height: 58,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Palette.ivory,
                  border: Border.all(color: Palette.gold, width: 3),
                  boxShadow: const [BoxShadow(color: Color(0x99fbbf5d), blurRadius: 8)],
                ),
                child: Text(letter,
                    style: const TextStyle(color: Palette.ink, fontWeight: FontWeight.w900, fontSize: 33)),
              ),
            ),
          const Icon(Icons.auto_awesome, color: Palette.gold, size: 24),
        ]),
      ),
      const Text('KELİME',
          style: TextStyle(
              fontSize: 48,
              letterSpacing: 1,
              height: 1,
              fontWeight: FontWeight.w900,
              color: Palette.gold,
              shadows: [Shadow(color: Colors.black, offset: Offset(0, 4), blurRadius: 8)])),
      const SizedBox(height: 4),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xffa4182b),
          border: Border.all(color: Palette.gold, width: 2),
          borderRadius: BorderRadius.circular(25),
        ),
        child: const Text('BUL',
            style: TextStyle(color: Colors.white, fontSize: 27, fontWeight: FontWeight.w900, letterSpacing: 4)),
      ),
    ]);
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String text;
  const _StatChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: royalBox(radius: 18),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: Palette.gold, size: 20),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
        ]),
      );
}

class _ChapterCard extends StatelessWidget {
  final String name, detail;
  final double progress;
  final VoidCallback onTap;
  const _ChapterCard({required this.name, required this.detail, required this.progress, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Ink(
            padding: const EdgeInsets.all(16),
            decoration: royalBox(),
            child: Column(children: [
              Row(children: [
                const Icon(Icons.location_on_rounded, color: Palette.gold),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
                ),
                const Icon(Icons.chevron_right_rounded, color: Palette.gold),
              ]),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(detail,
                    style: const TextStyle(color: Palette.gold, fontWeight: FontWeight.w800, letterSpacing: .5)),
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: progress,
                minHeight: 7,
                backgroundColor: const Color(0xff31577c),
                color: Palette.gold,
                borderRadius: BorderRadius.circular(6),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _PlayButton extends StatelessWidget {
  final String label;
  final String? sublabel;
  final VoidCallback onTap;
  const _PlayButton({required this.label, required this.onTap, this.sublabel});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: .85, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.elasticOut,
      builder: (_, s, child) => Transform.scale(scale: s, child: child),
      child: SizedBox(
        width: double.infinity,
        height: 66,
        child: ElevatedButton(
          onPressed: onTap,
          style: ElevatedButton.styleFrom(
            backgroundColor: Palette.green,
            foregroundColor: Colors.white,
            elevation: 8,
            shape: RoundedRectangleBorder(
              side: const BorderSide(color: Palette.gold, width: 2.5),
              borderRadius: BorderRadius.circular(33),
            ),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.play_arrow_rounded, size: 38),
            const SizedBox(width: 6),
            Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900, height: 1)),
              if (sublabel != null)
                Text(sublabel!, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _DailyCard extends StatelessWidget {
  final VoidCallback onTap;
  const _DailyCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final progress = AppScope.of(context).progress;
    final today = DateTime.now();
    final done = progress.isDailyDone(today);
    final streak = progress.streakOn(today);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: royalBox(),
            child: Row(children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done ? Palette.green : const Color(0xffff9f1c),
                ),
                child: Icon(done ? Icons.check_rounded : Icons.calendar_today_rounded, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Günlük Bulmaca #${dailyNumber(today)}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
                  Text(
                    done
                        ? 'Bugün tamamlandı · yarın yenisi gelecek'
                        : '+${Economy.dailyReward} altın ve seri ödülü seni bekliyor',
                    style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ]),
              ),
              Column(children: [
                const Icon(Icons.local_fire_department_rounded, color: Color(0xffff9f1c)),
                Text('$streak', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback onTap;
  const _NavItem(this.icon, this.text, this.onTap);

  @override
  Widget build(BuildContext context) => Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
            child: Column(children: [
              Icon(icon, color: Palette.gold, size: 25),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(text,
                    maxLines: 1,
                    style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.bold)),
              ),
            ]),
          ),
        ),
      );
}

void showSettings(BuildContext context) {
  final scope = AppScope.of(context);
  final progress = scope.progress;
  scope.feedback.play('button');
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: Palette.ivory,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: ListenableBuilder(
        listenable: progress,
        builder: (ctx, _) => SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Ayarlar', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 21)),
          SwitchListTile(
            value: progress.soundOn,
            onChanged: (v) {
              progress.soundOn = v;
              progress.save();
              scope.feedback.play('button');
            },
            title: const Text('Ses efektleri'),
            secondary: const Icon(Icons.volume_up_rounded),
          ),
          SwitchListTile(
            value: progress.hapticsOn,
            onChanged: (v) {
              progress.hapticsOn = v;
              progress.save();
            },
            title: const Text('Titreşim'),
            secondary: const Icon(Icons.vibration_rounded),
          ),
          SwitchListTile(
            value: progress.remindersOn,
            onChanged: (v) async {
              progress.reminderAsked = true;
              if (v) {
                await enableReminders(progress);
              } else {
                progress.remindersOn = false;
                progress.save();
                await Reminders.instance.reschedule(progress);
              }
            },
            title: const Text('Günlük hatırlatma'),
            subtitle: Text('Her akşam ${Reminders.hour}:${Reminders.minute}'),
            secondary: const Icon(Icons.notifications_rounded),
          ),
          ListTile(
            leading: const Icon(Icons.help_outline_rounded),
            title: const Text('Nasıl oynanır?'),
            onTap: () => _howToPlay(ctx),
          ),
          ListTile(
            leading: const Icon(Icons.share_rounded),
            title: const Text('Arkadaşına öner'),
            onTap: () => shareText('Türkiye\'yi gezerek kelime bulduğum bu oyunu sen de dene: Kelime Bul 🧩\n$storeLink'),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Gizlilik ve kaynaklar'),
            onTap: () => _credits(ctx),
          ),
          if (scope.ads.privacyOptionsRequired)
            ListTile(
              leading: const Icon(Icons.ads_click_rounded),
              title: const Text('Reklam gizlilik seçenekleri'),
              onTap: () => scope.ads.showPrivacyOptions(),
            ),
          ListTile(
            leading: const Icon(Icons.restart_alt_rounded, color: Palette.red),
            title: const Text('İlerlemeyi sıfırla', style: TextStyle(color: Palette.red)),
            onTap: () async {
              final ok = await confirm(ctx, 'İlerleme sıfırlansın mı?',
                  'Bölümler, yıldızlar, altınlar ve kartpostallar silinir. Bu işlem geri alınamaz.', 'Sıfırla');
              if (ok) progress.reset();
            },
          ),
          const SizedBox(height: 8),
        ])),
      ),
    ),
  );
}

void _howToPlay(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Nasıl oynanır?'),
      content: const SingleChildScrollView(
        child: Text(
          '• Parmağını çarktaki harflerin üzerinde gezdir; parmağını kaldırınca kelime denenir. '
          'İstersen harflere tek tek dokunup ortadaki ✓ ile onaylayabilirsin.\n\n'
          '• Bulmacadaki tüm kelimeleri bulunca bölüm biter. İpucu kullanmazsan 3 yıldız kazanırsın.\n\n'
          '• Bulmacada olmayan ama sözlükte bulunan kelimeler bonus sayılır ve altın kazandırır. '
          '${Economy.bonusJarSize} bonus kelimede kavanoz dolar.\n\n'
          '• Kelimeleri ${Economy.comboWindowSeconds} saniye içinde art arda bulursan kombo yaparsın ve ekstra altın kazanırsın.\n\n'
          '• İpuçları: 💡 ilk boş harfi, 🎯 seçtiğin kutuyu, 🚀 ${Economy.rocketLetters} rastgele harfi, '
          '🔤 bütün bir kelimeyi açar. Ücretsiz ipucun varsa önce o kullanılır.\n\n'
          '• Türkiye\'nin 50 güzel durağında 16\'şar bölüm var; bir durağı bitirince o yerin kartpostalını kazanır, '
          '"Biliyor muydun?" sorusunu cevaplarsın. Haritada rotanı izleyebilirsin.\n\n'
          '• Her gün: günlük bulmaca, 3 görev, giriş ödülü ve bir bedava şans çarkı. Zamana karşı modda '
          '$timeAttackSeconds saniyede rekor kırmaya çalış.\n\n'
          '• Puan topladıkça seviye atlar, yeni unvanlar kazanırsın. Altınla mağazadan harf temaları alabilirsin.',
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Anladım'))],
    ),
  );
}

Future<List<Map<String, dynamic>>> _loadPhotoCredits() async {
  try {
    final raw = await rootBundle.loadString('assets/backgrounds/credits.json');
    return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  } catch (_) {
    return const [];
  }
}

void _credits(BuildContext context) {
  const small = TextStyle(fontSize: 12.5, color: Colors.black87, height: 1.3);
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Gizlilik ve kaynaklar'),
      content: SizedBox(
        width: double.maxFinite,
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _loadPhotoCredits(),
          builder: (ctx, snap) => ListView(shrinkWrap: true, children: [
            const Text(
              'Kelime Bul üyelik istemez ve analiz aracı içermez. İlerlemen, altınların ve ayarların yalnızca bu cihazda '
              'saklanır ve kimseye gönderilmez. Hatırlatma bildirimleri de cihazda oluşturulur. Uygulamayı kaldırmak bu kayıtları siler.\n\n'
              'Reklamlar: Oyun Google AdMob ile menü ekranlarının altında banner reklam ve isteğe bağlı ödüllü reklam gösterir. '
              'İnternet bağlıyken AdMob reklam sunmak için cihaz reklam kimliği ve IP adresi gibi bilgileri kullanabilir. '
              'Avrupa\'da izin penceresiyle seçim yapabilir, sonra Ayarlar\'dan değiştirebilirsin. Reklam kimliğini '
              'telefonunun Google ayarlarından sıfırlayabilir veya silebilirsin. Oyunun kendisi internetsiz de oynanır.\n\n'
              'Sözlük: Kelime listesi Vikisözlük (CC BY-SA) madde başlıklarından, kelime sıklıkları '
              'hermitdave/FrequencyWords (OpenSubtitles, CC BY-SA 4.0) verisinden türetilmiştir.\n\n'
              'Harita: Natural Earth (kamu malı). Ses efektleri oyun için özgün olarak üretilmiştir. Geliştirici: Teknolojix\n\n'
              'Fotoğraflar (oyun ekranı için kırpılmış ve karartılmıştır):',
            ),
            const SizedBox(height: 8),
            if (snap.hasData && snap.data!.isEmpty) const Text('Fotoğraf bilgisi bulunamadı.', style: small),
            for (final c in snap.data ?? const <Map<String, dynamic>>[])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '${c['level']}. ${c['location']} — ${c['author']}, ${c['license']}\n${c['source']}',
                  style: small,
                ),
              ),
          ]),
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Kapat'))],
    ),
  );
}
