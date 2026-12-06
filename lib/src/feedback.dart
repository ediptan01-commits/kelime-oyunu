import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

import 'progress.dart';

/// Sound effects and vibration, both respecting the player's settings.
class GameFeedback {
  final Progress progress;
  final _players = <String, AudioPlayer>{};
  GameFeedback(this.progress);

  static const _volume = {'tap': 0.25, 'button': 0.4, 'shuffle': 0.4};

  void play(String name) {
    if (!progress.soundOn) return;
    final player = _players.putIfAbsent(name, () => AudioPlayer()..setPlayerMode(PlayerMode.lowLatency));
    player
        .stop()
        .then((_) => player.play(AssetSource('sounds/$name.wav'), volume: _volume[name] ?? 0.6))
        .catchError((Object _) {});
  }

  void tap() {
    play('tap');
    if (progress.hapticsOn) HapticFeedback.selectionClick();
  }

  void success() {
    play('success');
    if (progress.hapticsOn) HapticFeedback.mediumImpact();
  }

  void error() {
    play('error');
    if (progress.hapticsOn) HapticFeedback.heavyImpact();
  }

  void dispose() {
    for (final p in _players.values) {
      p.dispose();
    }
  }
}
