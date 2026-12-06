import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import '../theme/mood.dart';
import '../trips/forecast.dart';

/// Temperature bands that drive layering, from coldest to hottest.
enum Band {
  freezing('a heavy-coat day'),
  cold('a layers day'),
  mild('a light-jacket day'),
  warm('a one-layer day'),
  hot('a keep-it-light day');

  const Band(this.dayLabel);
  final String dayLabel;
}

/// Band for a "feels like" temperature in Celsius. A cozy mood dresses
/// one band warmer.
Band bandFor(double feelsLike, {Mood? mood}) {
  final t = mood == Mood.cozy ? feelsLike - 6 : feelsLike;
  if (t < 10) return Band.freezing;
  if (t < 16) return Band.cold;
  if (t < 22) return Band.mild;
  if (t < 28) return Band.warm;
  return Band.hot;
}

@immutable
class Weather {
  const Weather({
    required this.feelsLike,
    required this.rain,
    required this.windy,
    this.place,
  });

  /// Average "feels like" for the rest of the day, in Celsius.
  final double feelsLike;
  final bool rain;
  final bool windy;

  /// Set when the weather is for a fallback city, not her own location.
  final String? place;

  /// e.g. "14° and windy · a layers day".
  String describe({Mood? mood}) {
    final extra = rain
        ? ' and rainy'
        : windy
        ? ' and windy'
        : '';
    final where = place == null ? '' : ' in $place';
    return '${feelsLike.round()}°$extra$where · '
        '${bandFor(feelsLike, mood: mood).dayLabel}';
  }

  /// Reads an Open-Meteo forecast. Averages the hourly "feels like" from
  /// [now] until 20:00, because that is when she is out in it; a single
  /// reading at 7am would under-dress her for the afternoon or the
  /// reverse.
  factory Weather.fromOpenMeteo(
    Map<String, Object?> json,
    DateTime now, {
    String? place,
  }) {
    final current = json['current']! as Map<String, Object?>;
    final hourly = json['hourly']! as Map<String, Object?>;
    final times = (hourly['time']! as List).cast<String>();
    final temps = (hourly['apparent_temperature']! as List).cast<num>();
    final rainChance = (hourly['precipitation_probability']! as List)
        .cast<num?>();

    final out = <double>[];
    var rain = false;
    for (var i = 0; i < times.length; i++) {
      final t = DateTime.parse(times[i]);
      final sameDay =
          t.year == now.year && t.month == now.month && t.day == now.day;
      if (!sameDay || t.hour < now.hour || t.hour > 20) continue;
      out.add(temps[i].toDouble());
      if ((rainChance[i] ?? 0) >= 50) rain = true;
    }
    final feels = out.isEmpty
        ? (current['apparent_temperature']! as num).toDouble()
        : out.reduce((a, b) => a + b) / out.length;

    return Weather(
      feelsLike: feels,
      rain: rain,
      windy: (current['wind_speed_10m']! as num) >= 30,
      place: place,
    );
  }
}

const _fallback = (lat: 30.04, lon: 31.24, name: 'Cairo');

/// Her position, or null if location is off, denied or slow.
Future<({double lat, double lon})?> _locate() async {
  try {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }
    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: Duration(seconds: 8),
      ),
    );
    return (lat: p.latitude, lon: p.longitude);
  } catch (_) {
    return null;
  }
}

Future<Weather> fetchWeather({http.Client? client}) async {
  final here = await _locate();
  final lat = here?.lat ?? _fallback.lat;
  final lon = here?.lon ?? _fallback.lon;

  // Two decimals is about a kilometre: enough for weather, and no more
  // precise than it needs to be.
  final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
    'latitude': lat.toStringAsFixed(2),
    'longitude': lon.toStringAsFixed(2),
    'current': 'apparent_temperature,wind_speed_10m',
    'hourly': 'apparent_temperature,precipitation_probability',
    'forecast_days': '1',
    'timezone': 'auto',
  });
  final c = client ?? http.Client();
  try {
    final res = await c.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw http.ClientException('Weather returned ${res.statusCode}', uri);
    }
    return Weather.fromOpenMeteo(
      jsonDecode(res.body) as Map<String, Object?>,
      DateTime.now(),
      place: here == null ? _fallback.name : null,
    );
  } finally {
    if (client == null) c.close();
  }
}

/// Yesterday, today and the six days after, where she is. Yesterday is
/// there so the morning message can say "colder than yesterday".
Future<List<DayForecast>> fetchWeek({http.Client? client}) async {
  final here = await _locate();
  final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
    'latitude': (here?.lat ?? _fallback.lat).toStringAsFixed(2),
    'longitude': (here?.lon ?? _fallback.lon).toStringAsFixed(2),
    'daily':
        'apparent_temperature_max,apparent_temperature_min,'
        'precipitation_probability_max',
    'past_days': '1',
    'forecast_days': '7',
    'timezone': 'auto',
  });
  final c = client ?? http.Client();
  try {
    final res = await c.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw http.ClientException('Weather returned ${res.statusCode}', uri);
    }
    return daysFromOpenMeteo(jsonDecode(res.body) as Map<String, Object?>);
  } finally {
    if (client == null) c.close();
  }
}

/// The week's daily forecast, for the morning message.
final weekProvider = FutureProvider<List<DayForecast>>((ref) => fetchWeek());

/// Today's weather, fetched once per app start.
final weatherProvider = FutureProvider<Weather>((ref) => fetchWeather());
