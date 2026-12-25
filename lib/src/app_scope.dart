import 'package:flutter/widgets.dart';

import 'ads.dart';
import 'feedback.dart';
import 'models.dart';
import 'progress.dart';

/// Gives every screen access to the game data, progress and feedback.
class AppScope extends InheritedWidget {
  final GameContent content;
  final Progress progress;
  final GameFeedback feedback;
  final Ads ads;

  const AppScope({
    super.key,
    required this.content,
    required this.progress,
    required this.feedback,
    required this.ads,
    required super.child,
  });

  static AppScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope old) => false;
}
