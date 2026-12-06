import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'progress.dart';

/// Local daily reminders: "today's puzzle is ready" and "keep your streak".
///
/// Everything happens on the phone; nothing is sent anywhere. Reminders are
/// planned for the next few days each time the app opens or a daily puzzle is
/// solved, so a day already played gets no reminder.
class Reminders {
  Reminders._();
  static final instance = Reminders._();

  static const hour = 19, minute = 30;
  static const _days = 3;
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  bool get _supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<bool> _init() async {
    if (_ready) return true;
    if (!_supported) return false;
    try {
      tzdata.initializeTimeZones();
      try {
        final zone = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(zone.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
      }
      await _plugin.initialize(
        settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
      );
      _ready = true;
    } catch (_) {
      _ready = false;
    }
    return _ready;
  }

  /// Asks Android for permission to show notifications (Android 13+).
  Future<bool> requestPermission() async {
    if (!await _init()) return false;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Plans the next reminders, or removes them when reminders are off.
  Future<void> reschedule(Progress progress) async {
    if (!await _init()) return;
    try {
      await _plugin.cancelAll();
      if (!progress.remindersOn) return;
      final now = tz.TZDateTime.now(tz.local);
      final streak = progress.streakOn(DateTime.now());
      for (var d = 0; d < _days; d++) {
        final day = tz.TZDateTime(tz.local, now.year, now.month, now.day + d, hour, minute);
        if (day.isBefore(now)) continue;
        if (d == 0 && progress.isDailyDone(DateTime.now())) continue;
        final keepStreak = streak > 0 && d == 0;
        await _plugin.zonedSchedule(
          id: d + 1,
          scheduledDate: day,
          title: keepStreak ? '🔥 $streak günlük serini koru!' : 'Günlük bulmacan hazır 🧩',
          body: keepStreak
              ? 'Bugünün bulmacasını çöz, serin bozulmasın.'
              : _messages[(day.day + d) % _messages.length],
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'daily',
              'Günlük hatırlatma',
              channelDescription: 'Günlük bulmaca ve seri hatırlatmaları',
              importance: Importance.defaultImportance,
              priority: Priority.defaultPriority,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (_) {
      // Reminders are a nicety; never let them break the game.
    }
  }

  static const _messages = [
    'Yeni kelimeler seni bekliyor. Bugünün bulmacasını çözüp altın kazan!',
    'Günlük görevlerin yenilendi. Hadi bir tur atalım!',
    'Şans çarkın bugün bedava. Çevir ve ödülünü al!',
    'Türkiye turunda bir sonraki durak seni bekliyor.',
  ];
}
