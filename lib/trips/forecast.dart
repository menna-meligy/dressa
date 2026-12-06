import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../weather/weather.dart';

/// The weather for one whole day, as far as dressing goes.
@immutable
class DayForecast {
  const DayForecast({
    required this.date,
    required this.high,
    required this.low,
    required this.rain,
    this.typical = false,
  });

  final DateTime date;

  /// Warmest and coolest "feels like" of the day, in Celsius.
  final double high;
  final double low;
  final bool rain;

  /// True when this is not a forecast but what the same date was like
  /// last year, used for trips further off than forecasts reach.
  final bool typical;

  /// What it feels like while she is out: weighted toward the daytime.
  double get feelsLike => (high * 2 + low) / 3;

  Band get band => bandFor(feelsLike);

  Map<String, Object?> toJson() => {
    'date': _ymd(date),
    'high': high,
    'low': low,
    'rain': rain,
    'typical': typical,
  };

  factory DayForecast.fromJson(Map<String, Object?> json) => DayForecast(
    date: DateTime.parse(json['date']! as String),
    high: (json['high']! as num).toDouble(),
    low: (json['low']! as num).toDouble(),
    rain: json['rain']! as bool,
    typical: json['typical'] as bool? ?? false,
  );
}

String _ymd(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// A town or city found by name.
@immutable
class Place {
  const Place({
    required this.name,
    required this.country,
    required this.countryCode,
    required this.lat,
    required this.lon,
    this.region,
  });

  final String name;
  final String country;

  /// Two-letter ISO code, upper case. Drives the dress customs.
  final String countryCode;
  final double lat;
  final double lon;
  final String? region;

  /// e.g. "Kyoto, Japan".
  String get label => country.isEmpty ? name : '$name, $country';

  Map<String, Object?> toJson() => {
    'name': name,
    'country': country,
    'countryCode': countryCode,
    'lat': lat,
    'lon': lon,
    if (region != null) 'region': region,
  };

  factory Place.fromJson(Map<String, Object?> json) => Place(
    name: json['name']! as String,
    country: json['country'] as String? ?? '',
    countryCode: (json['countryCode'] as String? ?? '').toUpperCase(),
    lat: (json['lat']! as num).toDouble(),
    lon: (json['lon']! as num).toDouble(),
    region: json['region'] as String?,
  );
}

/// Reads Open-Meteo's place search reply.
List<Place> placesFromOpenMeteo(Map<String, Object?> json) => [
  for (final r in (json['results'] as List? ?? const []))
    if (r case final Map<String, Object?> m)
      Place(
        name: m['name']! as String,
        country: m['country'] as String? ?? '',
        countryCode: (m['country_code'] as String? ?? '').toUpperCase(),
        lat: (m['latitude']! as num).toDouble(),
        lon: (m['longitude']! as num).toDouble(),
        region: m['admin1'] as String?,
      ),
];

/// Towns and cities matching [query], best match first. [language] words
/// the names (an ISO code such as "en" or "ar").
Future<List<Place>> searchPlaces(
  String query, {
  String language = 'en',
  http.Client? client,
}) async {
  final q = query.trim();
  if (q.length < 2) return const [];
  final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
    'name': q,
    'count': '6',
    'language': language,
    'format': 'json',
  });
  final c = client ?? http.Client();
  try {
    final res = await c.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw http.ClientException('Place search returned ${res.statusCode}', uri);
    }
    return placesFromOpenMeteo(jsonDecode(res.body) as Map<String, Object?>);
  } finally {
    if (client == null) c.close();
  }
}

/// Reads the `daily` block of an Open-Meteo reply. Forecasts carry a
/// chance of rain; past weather carries how much fell.
List<DayForecast> daysFromOpenMeteo(
  Map<String, Object?> json, {
  bool typical = false,
  int shiftYears = 0,
}) {
  final daily = json['daily']! as Map<String, Object?>;
  final times = (daily['time']! as List).cast<String>();
  final highs = (daily['apparent_temperature_max']! as List).cast<num?>();
  final lows = (daily['apparent_temperature_min']! as List).cast<num?>();
  final chance = (daily['precipitation_probability_max'] as List?)
      ?.cast<num?>();
  final fell = (daily['precipitation_sum'] as List?)?.cast<num?>();
  return [
    for (var i = 0; i < times.length; i++)
      if (highs[i] != null && lows[i] != null)
        DayForecast(
          date: () {
            final d = DateTime.parse(times[i]);
            return DateTime(d.year + shiftYears, d.month, d.day);
          }(),
          high: highs[i]!.toDouble(),
          low: lows[i]!.toDouble(),
          rain: chance != null
              ? (chance[i] ?? 0) >= 50
              : (fell?[i] ?? 0) >= 2,
          typical: typical,
        ),
  ];
}

/// How many days ahead Open-Meteo forecasts reach.
const forecastReach = 15;

/// The weather for each day from [start] to [end] at a place.
///
/// Days within reach of a forecast get one. Days beyond it get what the
/// same dates were like last year, marked [DayForecast.typical]: a guide
/// to the season, not a prediction.
Future<List<DayForecast>> fetchDays(
  double lat,
  double lon,
  DateTime start,
  DateTime end, {
  DateTime? now,
  http.Client? client,
}) async {
  final today = now ?? DateTime.now();
  final day0 = DateTime(today.year, today.month, today.day);
  final from = DateTime(start.year, start.month, start.day);
  final to = DateTime(end.year, end.month, end.day);
  final lastForecast = day0.add(const Duration(days: forecastReach));
  final c = client ?? http.Client();

  Future<Map<String, Object?>> get(Uri uri) async {
    final res = await c.get(uri).timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) {
      throw http.ClientException('Weather returned ${res.statusCode}', uri);
    }
    return jsonDecode(res.body) as Map<String, Object?>;
  }

  final base = {
    'latitude': lat.toStringAsFixed(2),
    'longitude': lon.toStringAsFixed(2),
    'timezone': 'auto',
  };
  try {
    final out = <DayForecast>[];
    // The part a forecast covers.
    if (!from.isAfter(lastForecast) && !to.isBefore(day0)) {
      final a = from.isBefore(day0) ? day0 : from;
      final b = to.isAfter(lastForecast) ? lastForecast : to;
      out.addAll(
        daysFromOpenMeteo(
          await get(
            Uri.https('api.open-meteo.com', '/v1/forecast', {
              ...base,
              'daily':
                  'apparent_temperature_max,apparent_temperature_min,'
                  'precipitation_probability_max',
              'start_date': _ymd(a),
              'end_date': _ymd(b),
            }),
          ),
        ),
      );
    }
    // The rest: the same dates a year earlier.
    final restFrom = from.isAfter(lastForecast)
        ? from
        : lastForecast.add(const Duration(days: 1));
    if (!restFrom.isAfter(to)) {
      out.addAll(
        daysFromOpenMeteo(
          await get(
            Uri.https('archive-api.open-meteo.com', '/v1/archive', {
              ...base,
              'daily':
                  'apparent_temperature_max,apparent_temperature_min,'
                  'precipitation_sum',
              'start_date': _ymd(
                DateTime(restFrom.year - 1, restFrom.month, restFrom.day),
              ),
              'end_date': _ymd(DateTime(to.year - 1, to.month, to.day)),
            }),
          ),
          typical: true,
          shiftYears: 1,
        ),
      );
    }
    return out;
  } finally {
    if (client == null) c.close();
  }
}
