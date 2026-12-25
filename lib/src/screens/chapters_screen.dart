import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../theme.dart';
import '../widgets/ad_banner.dart';
import 'game_screen.dart';

/// All chapters as photo cards; locked chapters stay dimmed.
class ChaptersScreen extends StatelessWidget {
  const ChaptersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final content = scope.content;
    return Scaffold(
      bottomNavigationBar: const AdBanner(),
      backgroundColor: Palette.navy,
      appBar: _bar('Bölümler'),
      body: ListenableBuilder(
        listenable: scope.progress,
        builder: (context, _) {
          final progress = scope.progress;
          final current = content.chapterOf(progress.unlocked);
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: content.chapters.length,
            itemBuilder: (context, i) {
              final chapter = content.chapters[i];
              final first = content.firstLevelOf(i);
              final per = content.levelsPerChapter;
              final done = [for (var l = first; l < first + per; l++) if (progress.stars.containsKey(l)) l].length;
              final stars = [for (var l = first; l < first + per; l++) progress.stars[l] ?? 0].fold(0, (a, b) => a + b);
              final locked = first > progress.unlocked;
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _ChapterTile(
                  index: i,
                  name: chapter.name,
                  photo: chapter.photo,
                  done: done,
                  total: per,
                  stars: stars,
                  locked: locked,
                  current: i == current,
                  onTap: locked
                      ? null
                      : () {
                          scope.feedback.play('button');
                          Navigator.of(context)
                              .push(MaterialPageRoute<void>(builder: (_) => LevelsScreen(chapter: i)));
                        },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

PreferredSizeWidget _bar(String title) => AppBar(
      backgroundColor: Palette.navy,
      foregroundColor: Palette.gold,
      centerTitle: true,
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900, color: Palette.gold)),
    );

class _ChapterTile extends StatelessWidget {
  final int index, done, total, stars;
  final String name, photo;
  final bool locked, current;
  final VoidCallback? onTap;
  const _ChapterTile({
    required this.index,
    required this.name,
    required this.photo,
    required this.done,
    required this.total,
    required this.stars,
    required this.locked,
    required this.current,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          height: 120,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: current ? Palette.gold : const Color(0x66ffce66), width: current ? 2.5 : 1.2),
            boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 10, offset: Offset(0, 5))],
          ),
          child: Stack(fit: StackFit.expand, children: [
            const ColoredBox(color: Palette.navyLight),
            Image.asset(photo,
                fit: BoxFit.cover,
                color: locked ? const Color(0xff555555) : null,
                colorBlendMode: locked ? BlendMode.saturation : null,
                errorBuilder: (_, _, _) => const SizedBox.shrink()),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  Palette.navyDeep.withValues(alpha: locked ? .85 : .75),
                  Palette.navyDeep.withValues(alpha: locked ? .6 : .1),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('${index + 1}. DURAK',
                          style: const TextStyle(
                              color: Palette.gold, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 2)),
                      Text(name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 6),
                      if (!locked)
                        Row(children: [
                          Text('$done/$total',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                          const SizedBox(width: 10),
                          const Icon(Icons.star_rounded, color: Palette.gold, size: 18),
                          Text(' $stars/${total * 3}',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                        ]),
                    ],
                  ),
                ),
                Icon(
                  locked
                      ? Icons.lock_rounded
                      : done == total
                          ? Icons.verified_rounded
                          : Icons.play_circle_fill_rounded,
                  color: locked ? Colors.white54 : Palette.gold,
                  size: 38,
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Level bubbles of one chapter.
class LevelsScreen extends StatelessWidget {
  final int chapter;
  const LevelsScreen({super.key, required this.chapter});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final content = scope.content;
    final data = content.chapters[chapter];
    return Scaffold(
      bottomNavigationBar: const AdBanner(),
      appBar: _bar(data.name),
      body: PhotoBackground(
        photo: data.photo,
        darken: .55,
        child: ListenableBuilder(
          listenable: scope.progress,
          builder: (context, _) {
            final progress = scope.progress;
            final first = content.firstLevelOf(chapter);
            return GridView.builder(
              padding: const EdgeInsets.all(20),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 16,
                crossAxisSpacing: 14,
                childAspectRatio: .82,
              ),
              itemCount: content.levelsPerChapter,
              itemBuilder: (context, i) {
                final level = first + i;
                final locked = level > progress.unlocked;
                final stars = progress.stars[level];
                final isNext = level == progress.unlocked && stars == null;
                return GestureDetector(
                  onTap: locked
                      ? null
                      : () {
                          scope.feedback.play('button');
                          Navigator.of(context)
                              .push(MaterialPageRoute<void>(builder: (_) => GameScreen.level(level)));
                        },
                  child: Column(children: [
                    AspectRatio(
                      aspectRatio: 1,
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: locked
                                ? const [Color(0xff3b4a5c), Color(0xff1f2a38)]
                                : isNext
                                    ? const [Color(0xff3fe07a), Palette.green]
                                    : const [Color(0xffffefae), Color(0xffffb73b)],
                          ),
                          border: Border.all(color: Palette.gold, width: isNext ? 3 : 1.6),
                          boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 6, offset: Offset(0, 3))],
                        ),
                        child: locked
                            ? const Icon(Icons.lock_rounded, color: Colors.white38)
                            : Text('${level + 1}',
                                style: TextStyle(
                                    color: isNext ? Colors.white : Palette.ink,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900)),
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (stars != null) StarRow(stars),
                  ]),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
