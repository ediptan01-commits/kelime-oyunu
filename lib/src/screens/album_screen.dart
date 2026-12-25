import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../theme.dart';
import '../widgets/ad_banner.dart';
import '../widgets/dialogs.dart';

/// Postcards earned by finishing chapters.
class AlbumScreen extends StatelessWidget {
  const AlbumScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final content = scope.content;
    final progress = scope.progress;
    return Scaffold(
      bottomNavigationBar: const AdBanner(),
      backgroundColor: Palette.navy,
      appBar: AppBar(
        backgroundColor: Palette.navy,
        foregroundColor: Palette.gold,
        centerTitle: true,
        title: Text('Albüm  ${progress.postcards.length}/${content.chapters.length}',
            style: const TextStyle(fontWeight: FontWeight.w900, color: Palette.gold)),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 16,
          crossAxisSpacing: 14,
          childAspectRatio: .86,
        ),
        itemCount: content.chapters.length,
        itemBuilder: (context, i) {
          final chapter = content.chapters[i];
          final owned = progress.postcards.contains(i);
          return GestureDetector(
            onTap: () {
              scope.feedback.play('button');
              if (owned) {
                showPostcard(context, chapter, i).then((_) {
                  if (context.mounted && !progress.quizAnswered.contains(i)) {
                    showQuiz(context, chapter: chapter, index: i, onAnswer: (ok) => progress.answerQuiz(i, ok));
                  }
                });
              } else {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text('${i + 1}. duraktaki 16 bölümü bitirince bu kartpostal açılır.'),
                ));
              }
            },
            child: Transform.rotate(
              angle: (i.isEven ? -1 : 1) * .02,
              child: Container(
                padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
                decoration: BoxDecoration(
                  color: owned ? Palette.ivory : const Color(0xff1d3550),
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 8, offset: Offset(0, 4))],
                ),
                child: Column(children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: owned
                          ? Image.asset(chapter.photo,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const ColoredBox(color: Palette.navyLight))
                          : const ColoredBox(
                              color: Color(0xff122840),
                              child: Center(child: Icon(Icons.lock_rounded, color: Colors.white30, size: 40)),
                            ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(owned ? chapter.name : '${i + 1}. durak',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: owned ? Palette.ink : Colors.white54, fontWeight: FontWeight.w900, fontSize: 13)),
                ]),
              ),
            ),
          );
        },
      ),
    );
  }
}
