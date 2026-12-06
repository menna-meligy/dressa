import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../closet/closet_state.dart';
import '../state/inspiration_state.dart';
import '../state/style_state.dart';
import 'culture.dart';
import 'forecast.dart';
import 'packing.dart';

/// One trip: where, when, what for, and how much bag.
@immutable
class Trip {
  const Trip({
    required this.id,
    required this.place,
    required this.start,
    required this.end,
    required this.activities,
    required this.luggage,
    this.forecast = const [],
    this.ticked = const {},
  });

  final String id;
  final Place place;
  final DateTime start;
  final DateTime end;
  final Set<TripActivity> activities;
  final Luggage luggage;

  /// The weather fetched for the trip's days, kept so the suitcase can
  /// be opened offline. Empty until the first fetch succeeds.
  final List<DayForecast> forecast;

  /// What she has already put in the bag: `item:ID` and `extra:NAME`.
  final Set<String> ticked;

  int get days => end.difference(start).inDays + 1;

  Trip copyWith({List<DayForecast>? forecast, Set<String>? ticked}) => Trip(
    id: id,
    place: place,
    start: start,
    end: end,
    activities: activities,
    luggage: luggage,
    forecast: forecast ?? this.forecast,
    ticked: ticked ?? this.ticked,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'place': place.toJson(),
    'start': start.toIso8601String(),
    'end': end.toIso8601String(),
    'activities': [for (final a in activities) a.name],
    'luggage': luggage.name,
    'forecast': [for (final d in forecast) d.toJson()],
    'ticked': ticked.toList(),
  };

  factory Trip.fromJson(Map<String, Object?> json) => Trip(
    id: json['id']! as String,
    place: Place.fromJson((json['place']! as Map).cast<String, Object?>()),
    start: DateTime.parse(json['start']! as String),
    end: DateTime.parse(json['end']! as String),
    activities: {
      for (final a in json['activities']! as List)
        TripActivity.values.byName(a as String),
    },
    luggage: Luggage.values.byName(json['luggage']! as String),
    forecast: [
      for (final d in json['forecast'] as List? ?? const [])
        DayForecast.fromJson((d as Map).cast<String, Object?>()),
    ],
    ticked: {...(json['ticked'] as List? ?? const []).cast<String>()},
  );
}

abstract interface class TripStore {
  List<Trip> all();
  Future<void> put(Trip trip);
  Future<void> delete(String id);
}

class HiveTripStore implements TripStore {
  HiveTripStore._(this._box);

  final Box<String> _box;

  /// Hive must already be initialised (the closet store does this).
  static Future<HiveTripStore> open() async =>
      HiveTripStore._(await Hive.openBox<String>('trips'));

  @override
  List<Trip> all() => [
    for (final s in _box.values)
      Trip.fromJson(jsonDecode(s) as Map<String, Object?>),
  ];

  @override
  Future<void> put(Trip trip) => _box.put(trip.id, jsonEncode(trip.toJson()));

  @override
  Future<void> delete(String id) => _box.delete(id);
}

class MemoryTripStore implements TripStore {
  final _trips = <String, Trip>{};

  @override
  List<Trip> all() => _trips.values.toList();

  @override
  Future<void> put(Trip trip) async => _trips[trip.id] = trip;

  @override
  Future<void> delete(String id) async => _trips.remove(id);
}

final tripStoreProvider = Provider<TripStore>(
  (ref) => throw UnimplementedError('tripStoreProvider must be overridden'),
);

/// Fetches the weather for a trip. Swapped out in tests.
typedef DayFetcher =
    Future<List<DayForecast>> Function(
      double lat,
      double lon,
      DateTime start,
      DateTime end,
    );

final dayFetcherProvider = Provider<DayFetcher>(
  (ref) => (lat, lon, start, end) => fetchDays(lat, lon, start, end),
);

/// Trips whose last weather lookup failed, so the page can offer to try
/// again instead of waiting forever.
class _FailedNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void mark(String id, {required bool failed}) => state = failed
      ? {...state, id}
      : {
          for (final x in state)
            if (x != id) x,
        };
}

final tripWeatherFailedProvider =
    NotifierProvider<_FailedNotifier, Set<String>>(_FailedNotifier.new);

class TripsNotifier extends Notifier<List<Trip>> {
  @override
  List<Trip> build() => _sorted(ref.watch(tripStoreProvider).all());

  /// Soonest first.
  static List<Trip> _sorted(List<Trip> trips) =>
      [...trips]..sort((a, b) => a.start.compareTo(b.start));

  Future<void> _save(Trip trip) async {
    state = _sorted([
      for (final t in state)
        if (t.id != trip.id) t,
      trip,
    ]);
    await ref.read(tripStoreProvider).put(trip);
  }

  /// Saves a new trip, then looks up its weather.
  Future<void> add(Trip trip) async {
    await _save(trip);
    await refreshWeather(trip.id);
  }

  /// Fetches the trip's weather again. Returns false, and keeps what was
  /// saved before, when it can't be reached.
  Future<bool> refreshWeather(String id) async {
    final trip = state.where((t) => t.id == id).firstOrNull;
    if (trip == null) return false;
    final failed = ref.read(tripWeatherFailedProvider.notifier);
    failed.mark(id, failed: false);
    final ok = await _fetch(trip);
    if (!ok) failed.mark(id, failed: true);
    return ok;
  }

  Future<bool> _fetch(Trip trip) async {
    final id = trip.id;
    try {
      final days = await ref.read(dayFetcherProvider)(
        trip.place.lat,
        trip.place.lon,
        trip.start,
        trip.end,
      );
      if (days.isEmpty) return false;
      // The trip may have been ticked or removed while this was out.
      final now = state.where((t) => t.id == id).firstOrNull;
      if (now == null) return false;
      await _save(now.copyWith(forecast: days));
      return true;
    } catch (e) {
      debugPrint('Trip weather failed: $e');
      return false;
    }
  }

  Future<void> toggleTick(String id, String key) async {
    final trip = state.where((t) => t.id == id).firstOrNull;
    if (trip == null) return;
    final ticked = {...trip.ticked};
    if (!ticked.remove(key)) ticked.add(key);
    await _save(trip.copyWith(ticked: ticked));
  }

  Future<void> remove(String id) async {
    state = [
      for (final t in state)
        if (t.id != id) t,
    ];
    await ref.read(tripStoreProvider).delete(id);
  }
}

final tripsProvider = NotifierProvider<TripsNotifier, List<Trip>>(
  TripsNotifier.new,
);

/// The suitcase for one trip, rebuilt when the closet, her taste or the
/// trip's weather changes. Null until the weather has been fetched.
final packingPlanProvider = Provider.family<PackingPlan?, String>((ref, id) {
  final trip = ref.watch(
    tripsProvider.select((ts) => ts.where((t) => t.id == id).firstOrNull),
  );
  if (trip == null || trip.forecast.isEmpty) return null;
  final style = ref.watch(styleProvider.select((s) => s.profile));
  final seed = ref.watch(inspirationProvider.select((i) => i.seed));
  return planPacking(
    closet: ref.watch(closetProvider),
    forecast: trip.forecast,
    activities: trip.activities,
    culture: cultureFor(trip.place.countryCode),
    luggage: trip.luggage,
    profile: style.withSeed(seed),
  );
});
