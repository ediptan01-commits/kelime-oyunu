import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'src/ads.dart';
import 'src/app_scope.dart';
import 'src/feedback.dart';
import 'src/models.dart';
import 'src/progress.dart';
import 'src/screens/home_screen.dart';
import 'src/screens/intro_screen.dart';
import 'src/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Hide the top status bar; keep the bottom navigation bar.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: [SystemUiOverlay.bottom]);
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final results = await Future.wait([
    SharedPreferences.getInstance(),
    GameContent.load(rootBundle),
  ]);
  final progress = Progress.load(results[0] as SharedPreferences);
  final content = results[1] as GameContent;
  if (progress.unlocked >= content.levelCount) progress.unlocked = content.levelCount - 1;
  runApp(KelimeBulApp(content: content, progress: progress, ads: AdMobAds.forPlatform()));
}

class KelimeBulApp extends StatefulWidget {
  final GameContent content;
  final Progress progress;
  final Ads? ads;
  const KelimeBulApp({super.key, required this.content, required this.progress, this.ads});

  @override
  State<KelimeBulApp> createState() => _KelimeBulAppState();
}

class _KelimeBulAppState extends State<KelimeBulApp> {
  late final feedback = GameFeedback(widget.progress);
  late final Ads ads = widget.ads ?? NoAds();

  @override
  void initState() {
    super.initState();
    // Ask for consent (where required) once the first screen is up.
    WidgetsBinding.instance.addPostFrameCallback((_) => ads.start());
  }

  @override
  void dispose() {
    feedback.dispose();
    ads.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      content: widget.content,
      progress: widget.progress,
      feedback: feedback,
      ads: ads,
      child: MaterialApp(
        title: 'Kelime Bul',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: widget.progress.introSeen ? const HomeScreen() : const IntroScreen(),
      ),
    );
  }
}
