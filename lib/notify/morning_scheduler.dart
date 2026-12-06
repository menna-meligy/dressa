import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// One notification, ready to hand to the phone.
@immutable
class MorningMessage {
  const MorningMessage({
    required this.when,
    required this.title,
    required this.body,
  });

  /// Local wall-clock time.
  final DateTime when;
  final String title;
  final String body;
}

/// Hands morning messages to the phone to show at their times.
abstract interface class MorningScheduler {
  /// False where notifications can't be scheduled for later (browsers).
  bool get supported;

  /// Asks her for permission. True if she agreed.
  Future<bool> requestPermission();

  /// Replaces everything scheduled before with [messages].
  Future<void> schedule(List<MorningMessage> messages);

  Future<void> cancelAll();
}

/// Used in browsers and tests: nothing can be scheduled.
class NoScheduler implements MorningScheduler {
  const NoScheduler();

  @override
  bool get supported => false;

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> schedule(List<MorningMessage> messages) async {}

  @override
  Future<void> cancelAll() async {}
}

/// Phones: local notifications, scheduled on the device. Nothing is sent
/// to a server, and the messages are written while the app is open, so
/// they carry the forecast as it stood when she last opened it.
///
/// NOTE: written against the plugin's documented interface and compiled,
/// but never run: this build machine has no phone toolchain. On Android
/// the manifest also needs the plugin's boot receiver for notifications
/// to survive a restart.
class LocalScheduler implements MorningScheduler {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static bool get _phone =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  @override
  bool get supported => _phone;

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (_) {
      // Falls back to UTC; times would be off, so better than nothing
      // but worth knowing about.
      debugPrint('Could not read the phone time zone');
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        // Permission is asked for when she turns the reminder on, not
        // when the app starts.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  @override
  Future<bool> requestPermission() async {
    if (!_phone) return false;
    await _init();
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, sound: true) ??
          false;
    }
    return await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission() ??
        false;
  }

  @override
  Future<void> schedule(List<MorningMessage> messages) async {
    if (!_phone) return;
    await _init();
    await _plugin.cancelAll();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'morning',
        'Morning outfit',
        channelDescription: 'What to wear today, each morning',
        importance: Importance.defaultImportance,
      ),
      iOS: DarwinNotificationDetails(),
    );
    for (var i = 0; i < messages.length; i++) {
      final m = messages[i];
      await _plugin.zonedSchedule(
        id: i,
        scheduledDate: tz.TZDateTime(
          tz.local,
          m.when.year,
          m.when.month,
          m.when.day,
          m.when.hour,
          m.when.minute,
        ),
        notificationDetails: details,
        // Within a few minutes of the time is fine for a morning nudge,
        // and needs no special alarm permission on Android.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: m.title,
        body: m.body,
      );
    }
  }

  @override
  Future<void> cancelAll() async {
    if (!_phone) return;
    await _init();
    await _plugin.cancelAll();
  }
}

final morningSchedulerProvider = Provider<MorningScheduler>(
  (ref) => LocalScheduler(),
);
