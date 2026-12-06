import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/profile_state.dart';

/// When the morning message goes out, and which days she works.
@immutable
class NotifySettings {
  const NotifySettings({
    this.enabled = false,
    this.hour = 7,
    this.minute = 30,
    this.workdays = const {1, 2, 3, 4, 5},
  });

  /// Off until she turns it on: the phone asks permission at that point.
  final bool enabled;
  final int hour;
  final int minute;

  /// Weekdays she usually dresses for work, 1 for Monday to 7 for
  /// Sunday. Only a starting guess; what she logs overrides it.
  final Set<int> workdays;

  NotifySettings copyWith({
    bool? enabled,
    int? hour,
    int? minute,
    Set<int>? workdays,
  }) => NotifySettings(
    enabled: enabled ?? this.enabled,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
    workdays: workdays ?? this.workdays,
  );

  String encode() => jsonEncode({
    'enabled': enabled,
    'hour': hour,
    'minute': minute,
    'workdays': workdays.toList()..sort(),
  });

  static NotifySettings decode(String? raw) {
    if (raw == null) return const NotifySettings();
    try {
      final m = jsonDecode(raw) as Map<String, Object?>;
      return NotifySettings(
        enabled: m['enabled'] as bool? ?? false,
        hour: m['hour'] as int? ?? 7,
        minute: m['minute'] as int? ?? 30,
        workdays: {...(m['workdays'] as List? ?? const [1, 2, 3, 4, 5]).cast<int>()},
      );
    } catch (_) {
      return const NotifySettings();
    }
  }
}

class NotifySettingsNotifier extends Notifier<NotifySettings> {
  static const _key = 'morning';

  @override
  NotifySettings build() =>
      NotifySettings.decode(ref.watch(profileStoreProvider).setting(_key));

  Future<void> set(NotifySettings next) async {
    state = next;
    await ref.read(profileStoreProvider).saveSetting(_key, next.encode());
  }
}

final notifySettingsProvider =
    NotifierProvider<NotifySettingsNotifier, NotifySettings>(
      NotifySettingsNotifier.new,
    );
