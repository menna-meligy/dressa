import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../engine/cycle.dart';

/// Cycle settings never leave the device.
abstract interface class CycleStore {
  CycleSettings load();
  Future<void> save(CycleSettings settings);
  Future<void> clear();
}

class HiveCycleStore implements CycleStore {
  HiveCycleStore._(this._box);

  final Box<String> _box;

  /// Hive must already be initialised (the closet store does this).
  static Future<HiveCycleStore> open() async =>
      HiveCycleStore._(await Hive.openBox<String>('cycle'));

  @override
  CycleSettings load() {
    final raw = _box.get('settings');
    return raw == null
        ? const CycleSettings()
        : CycleSettings.fromJson(jsonDecode(raw) as Map<String, Object?>);
  }

  @override
  Future<void> save(CycleSettings settings) =>
      _box.put('settings', jsonEncode(settings.toJson()));

  @override
  Future<void> clear() => _box.clear();
}

class MemoryCycleStore implements CycleStore {
  CycleSettings? _settings;

  @override
  CycleSettings load() => _settings ?? const CycleSettings();

  @override
  Future<void> save(CycleSettings settings) async => _settings = settings;

  @override
  Future<void> clear() async => _settings = null;
}

final cycleStoreProvider = Provider<CycleStore>(
  (ref) => throw UnimplementedError('cycleStoreProvider must be overridden'),
);

class CycleNotifier extends Notifier<CycleSettings> {
  @override
  CycleSettings build() => ref.watch(cycleStoreProvider).load();

  Future<void> _set(CycleSettings next) async {
    state = next;
    await ref.read(cycleStoreProvider).save(next);
  }

  /// Turning it off erases the stored dates, not just hides them.
  Future<void> setEnabled(bool enabled) async {
    if (enabled) {
      await _set(state.copyWith(enabled: true));
    } else {
      state = const CycleSettings();
      await ref.read(cycleStoreProvider).clear();
    }
  }

  Future<void> setLastPeriodStart(DateTime day) =>
      _set(state.copyWith(lastPeriodStart: day));

  Future<void> setCycleLength(int days) =>
      _set(state.copyWith(cycleLength: days));
}

final cycleProvider = NotifierProvider<CycleNotifier, CycleSettings>(
  CycleNotifier.new,
);
