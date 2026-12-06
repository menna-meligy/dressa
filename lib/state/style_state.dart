import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../engine/outfit_engine.dart';
import '../engine/style_profile.dart';
import '../theme/mood.dart';

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// Where the learned weights and the record of what was worn live.
abstract interface class StyleStore {
  Map<String, double> weights();
  Future<void> saveWeights(Map<String, double> weights);

  /// Day key to the ids of the pieces worn that day.
  Map<String, List<String>> wearLog();
  Future<void> saveWear(String day, List<String> ids);
  Future<void> deleteWear(String day);
}

class HiveStyleStore implements StyleStore {
  HiveStyleStore._(this._box);

  final Box<String> _box;

  /// Hive must already be initialised (the closet store does this).
  static Future<HiveStyleStore> open() async =>
      HiveStyleStore._(await Hive.openBox<String>('style'));

  @override
  Map<String, double> weights() {
    final raw = _box.get('weights');
    if (raw == null) return {};
    return (jsonDecode(raw) as Map<String, Object?>).map(
      (k, v) => MapEntry(k, (v! as num).toDouble()),
    );
  }

  @override
  Future<void> saveWeights(Map<String, double> weights) =>
      _box.put('weights', jsonEncode(weights));

  @override
  Map<String, List<String>> wearLog() => {
    for (final key in _box.keys.cast<String>())
      if (key.startsWith('wear:'))
        key.substring(5): (jsonDecode(_box.get(key)!) as List).cast<String>(),
  };

  @override
  Future<void> saveWear(String day, List<String> ids) =>
      _box.put('wear:$day', jsonEncode(ids));

  @override
  Future<void> deleteWear(String day) => _box.delete('wear:$day');
}

class MemoryStyleStore implements StyleStore {
  Map<String, double> _weights = {};
  final _wear = <String, List<String>>{};

  @override
  Map<String, double> weights() => _weights;

  @override
  Future<void> saveWeights(Map<String, double> weights) async =>
      _weights = weights;

  @override
  Map<String, List<String>> wearLog() => _wear;

  @override
  Future<void> saveWear(String day, List<String> ids) async => _wear[day] = ids;

  @override
  Future<void> deleteWear(String day) async => _wear.remove(day);
}

final styleStoreProvider = Provider<StyleStore>(
  (ref) => throw UnimplementedError('styleStoreProvider must be overridden'),
);

@immutable
class StyleState {
  const StyleState({required this.profile, required this.wearLog});

  final StyleProfile profile;
  final Map<String, List<String>> wearLog;

  /// The pieces logged as worn on [day], or null if nothing was logged.
  List<String>? wornOn(DateTime day) => wearLog[dayKey(day)];

  /// Pieces worn in the [days] days before [today]. The engine steers
  /// away from these so she isn't offered yesterday's outfit again.
  Set<String> recentlyWorn(DateTime today, {int days = 2}) => {
    for (var i = 1; i <= days; i++)
      ...?wearLog[dayKey(today.subtract(Duration(days: i)))],
  };
}

class StyleNotifier extends Notifier<StyleState> {
  @override
  StyleState build() {
    final store = ref.watch(styleStoreProvider);
    return StyleState(
      profile: StyleProfile(store.weights()),
      wearLog: store.wearLog(),
    );
  }

  StyleProfile _learn(Outfit outfit, Mood mood, double strength) =>
      state.profile.learned(
        pieces: outfit.pieces,
        top: outfit.top,
        bottom: outfit.bottom,
        mood: mood,
        strength: strength,
      );

  /// She chose this outfit for [day]: learn from it and log it.
  /// [occasion] is remembered against the weekday, so the app learns
  /// which days are workdays for her.
  Future<void> wore(
    Outfit outfit,
    Mood? mood,
    DateTime day, {
    String? occasion,
  }) async {
    final ids = [for (final p in outfit.pieces) p.id];
    var profile = mood == null
        ? state.profile
        : _learn(outfit, mood, StyleProfile.wore);
    if (occasion != null) profile = profile.withHabit(day.weekday, occasion);
    state = StyleState(
      profile: profile,
      wearLog: {...state.wearLog, dayKey(day): ids},
    );
    final store = ref.read(styleStoreProvider);
    await store.saveWeights(profile.weights);
    await store.saveWear(dayKey(day), ids);
  }

  /// She changed her mind about [day]: the log entry goes, so the
  /// suggestions come back. What the app learned from the choice stays;
  /// it was still a look she picked.
  Future<void> unwear(DateTime day) async {
    state = StyleState(
      profile: state.profile,
      wearLog: {
        for (final e in state.wearLog.entries)
          if (e.key != dayKey(day)) e.key: e.value,
      },
    );
    await ref.read(styleStoreProvider).deleteWear(dayKey(day));
  }

  /// She asked to see another: a small nudge away from this one.
  Future<void> skipped(Outfit outfit, Mood mood) async {
    final profile = _learn(outfit, mood, StyleProfile.skipped);
    state = StyleState(profile: profile, wearLog: state.wearLog);
    await ref.read(styleStoreProvider).saveWeights(profile.weights);
  }
}

final styleProvider = NotifierProvider<StyleNotifier, StyleState>(
  StyleNotifier.new,
);
