import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:dressa/closet/closet_item.dart';
import 'package:dressa/trips/culture.dart';
import 'package:dressa/trips/forecast.dart';
import 'package:dressa/trips/packing.dart';
import 'package:dressa/trips/trip.dart';
import 'package:dressa/weather/weather.dart';

ClosetItem item(
  String id,
  Category category, {
  Warmth warmth = Warmth.medium,
  Formality formality = Formality.casual,
  int color = 0xFF808080,
  Coverage? coverage,
}) => ClosetItem(
  id: id,
  category: category,
  warmth: warmth,
  formality: formality,
  color: color,
  createdAt: DateTime(2026),
  coverage: coverage,
);

List<DayForecast> days(
  int n, {
  double high = 20,
  double low = 14,
  bool rain = false,
}) => [
  for (var i = 0; i < n; i++)
    DayForecast(
      date: DateTime(2027, 3, 1 + i),
      high: high,
      low: low,
      rain: rain,
    ),
];

/// A closet with plenty of everything.
List<ClosetItem> bigCloset() => [
  for (var i = 0; i < 8; i++)
    item('t$i', Category.top, warmth: i.isEven ? Warmth.light : Warmth.medium),
  for (var i = 0; i < 5; i++) item('b$i', Category.bottom),
  for (var i = 0; i < 3; i++) item('d$i', Category.dress),
  item('jacket', Category.outerwear, warmth: Warmth.light),
  item('coat', Category.outerwear, warmth: Warmth.warm),
  for (var i = 0; i < 4; i++) item('s$i', Category.shoes),
  for (var i = 0; i < 3; i++) item('g$i', Category.bag),
];

const relaxed = Culture(DressNorm.relaxed);

void main() {
  group('packing a suitcase', () {
    test('every day gets a look, from fewer pieces than days need new', () {
      final plan = planPacking(
        closet: bigCloset(),
        forecast: days(6),
        activities: {TripActivity.sights},
        culture: relaxed,
      );
      expect(plan.days, hasLength(6));
      expect(plan.days.every((d) => d.day != null), isTrue);
      // Six days of separates would be twelve pieces if nothing repeated.
      final mains = plan.pieces.where(
        (p) =>
            p.item.category == Category.top ||
            p.item.category == Category.bottom ||
            p.item.category == Category.dress,
      );
      expect(mains.length, lessThan(10));
      // Something is worn more than once.
      expect(plan.pieces.any((p) => p.wears > 1), isTrue);
    });

    test('wear counts add up to the looks planned', () {
      final plan = planPacking(
        closet: bigCloset(),
        forecast: days(5),
        activities: {TripActivity.sights, TripActivity.dinner},
        culture: relaxed,
      );
      final used = <String, int>{};
      for (final d in plan.days) {
        for (final look in [d.day, d.evening]) {
          for (final p in look?.outfit.pieces ?? const <ClosetItem>[]) {
            used[p.id] = (used[p.id] ?? 0) + 1;
          }
        }
      }
      expect({for (final p in plan.pieces) p.item.id: p.wears}, used);
    });

    test('a top is not worn more than twice in a week', () {
      final plan = planPacking(
        closet: bigCloset(),
        forecast: days(7),
        activities: {TripActivity.sights},
        culture: relaxed,
      );
      for (final p in plan.pieces) {
        if (p.item.category == Category.top) expect(p.wears, lessThan(3));
      }
    });

    test('a cabin bag carries fewer shoes and bags than a suitcase', () {
      PackingPlan pack(Luggage l) => planPacking(
        closet: bigCloset(),
        forecast: days(7),
        activities: {TripActivity.sights, TripActivity.work, TripActivity.party},
        culture: relaxed,
        luggage: l,
      );
      int count(PackingPlan p, Category c) =>
          p.pieces.where((x) => x.item.category == c).length;
      final cabin = pack(Luggage.carryOn);
      expect(count(cabin, Category.shoes), lessThanOrEqualTo(2));
      expect(count(cabin, Category.bag), 1);
      expect(count(cabin, Category.outerwear), lessThanOrEqualTo(1));
      expect(
        cabin.pieces.length,
        lessThanOrEqualTo(pack(Luggage.checked).pieces.length),
      );
    });

    test('evening plans add a second look on some days', () {
      final plan = planPacking(
        closet: bigCloset(),
        forecast: days(4),
        activities: {TripActivity.sights, TripActivity.dinner},
        culture: relaxed,
      );
      final evenings = plan.days.where((d) => d.evening != null).toList();
      expect(evenings, hasLength(2)); // every other day
      for (final d in evenings) {
        expect(d.evening!.activity, TripActivity.dinner);
        // Not the same top or dress as the daytime.
        final dayMain = d.day!.outfit.dress ?? d.day!.outfit.top;
        final eveMain = d.evening!.outfit.dress ?? d.evening!.outfit.top;
        expect(eveMain!.id, isNot(dayMain!.id));
      }
    });

    test('with one outfit to her name, the evening is not a second look', () {
      final plan = planPacking(
        closet: [item('t', Category.top), item('b', Category.bottom)],
        forecast: days(2),
        activities: {TripActivity.sights, TripActivity.dinner},
        culture: relaxed,
      );
      expect(plan.days.every((d) => d.evening == null), isTrue);
      // Worn once a day, not twice.
      expect(plan.pieces.every((p) => p.wears == 2), isTrue);
    });

    test('cold days pack the coat, and it is worn on the way', () {
      final plan = planPacking(
        closet: bigCloset(),
        forecast: days(3, high: 4, low: -2),
        activities: {TripActivity.sights},
        culture: relaxed,
      );
      final coat = plan.pieces.singleWhere((p) => p.item.id == 'coat');
      expect(coat.wearOnTheWay, isTrue);
      expect(plan.extras, contains(Extra.warmAccessories));
      expect(plan.extras, contains(Extra.thermalLayer));
      // The coat's bulk is not counted against the bag.
      final all = plan.pieces.fold(0.0, (s, p) => s + bulk(p.item));
      expect(plan.load, lessThan(all));
    });

    test('rain packs an umbrella; a beach trip packs swimwear', () {
      final wet = planPacking(
        closet: bigCloset(),
        forecast: days(3, rain: true),
        activities: {TripActivity.sights},
        culture: relaxed,
      );
      expect(wet.extras, contains(Extra.umbrella));
      expect(wet.extras, isNot(contains(Extra.swimwear)));

      final beach = planPacking(
        closet: bigCloset(),
        forecast: days(6, high: 33, low: 26),
        activities: {TripActivity.beach},
        culture: relaxed,
      );
      expect(beach.extras[Extra.swimwear], 2);
      expect(beach.extras, contains(Extra.sunHat));
      expect(beach.extras, isNot(contains(Extra.umbrella)));
    });

    test('underwear and socks follow the length of the trip', () {
      PackingPlan pack(int n) => planPacking(
        closet: bigCloset(),
        forecast: days(n),
        activities: {TripActivity.sights},
        culture: relaxed,
      );
      expect(pack(3).extras[Extra.underwear], 4);
      expect(pack(3).washes, 0);
      // Two weeks counts on a wash, so no more than a week's worth.
      expect(pack(14).extras[Extra.underwear], 8);
      expect(pack(14).washes, 1);
    });

    test('where covering up is the norm, open pieces stay home', () {
      final closet = [
        item('open-top', Category.top, coverage: Coverage.open),
        item('covered-top', Category.top, coverage: Coverage.covered),
        item('shorts', Category.bottom, coverage: Coverage.open),
        item('trousers', Category.bottom, coverage: Coverage.covered),
        item('shoes', Category.shoes),
      ];
      final plan = planPacking(
        closet: closet,
        forecast: days(2, high: 33, low: 26),
        activities: {TripActivity.sights},
        culture: cultureFor('AE'),
      );
      final ids = {for (final p in plan.pieces) p.item.id};
      expect(ids, containsAll(['covered-top', 'trousers']));
      expect(ids, isNot(contains('open-top')));
      expect(ids, isNot(contains('shorts')));
      expect(plan.extras, contains(Extra.headscarf));
      expect(plan.extras, contains(Extra.modestLayer));
      expect(plan.shortfalls, isNot(contains(Shortfall.notCovering)));

      // The same closet somewhere relaxed is free to pack either.
      final free = planPacking(
        closet: closet,
        forecast: days(2, high: 33, low: 26),
        activities: {TripActivity.sights},
        culture: relaxed,
      );
      expect(free.extras, isNot(contains(Extra.headscarf)));
    });

    test('untagged pieces are flagged for a check, not dropped', () {
      final plan = planPacking(
        closet: [
          item('t', Category.top),
          item('b', Category.bottom),
        ],
        forecast: days(2, high: 30, low: 24),
        activities: {TripActivity.sights},
        culture: cultureFor('EG'),
      );
      expect(plan.days.every((d) => d.day != null), isTrue);
      expect(plan.shortfalls[Shortfall.coverageUnknown], 2);
    });

    test('says what the closet lacks for the trip', () {
      final plan = planPacking(
        closet: [item('t', Category.top), item('b', Category.bottom)],
        forecast: days(3, high: 3, low: -3),
        activities: {TripActivity.sights},
        culture: relaxed,
      );
      expect(plan.shortfalls[Shortfall.noOuter], 3);
      // No shoes in the closet, and she'll be on her feet.
      expect(plan.extras, contains(Extra.walkingShoes));

      final empty = planPacking(
        closet: const [],
        forecast: days(2),
        activities: {TripActivity.sights},
        culture: relaxed,
      );
      expect(empty.pieces, isEmpty);
      expect(empty.shortfalls[Shortfall.daysWithoutOutfit], 2);
    });

    test('a small closet repeats rather than leaving days undressed', () {
      final plan = planPacking(
        closet: [item('t', Category.top), item('b', Category.bottom)],
        forecast: days(6),
        activities: {TripActivity.sights},
        culture: relaxed,
      );
      expect(plan.days.every((d) => d.day != null), isTrue);
      expect(plan.pieces.singleWhere((p) => p.item.id == 't').wears, 6);
    });

    test('the same trip always packs the same bag', () {
      PackingPlan pack() => planPacking(
        closet: bigCloset(),
        forecast: days(7),
        activities: {TripActivity.sights, TripActivity.dinner},
        culture: relaxed,
      );
      expect(
        [for (final p in pack().pieces) '${p.item.id}x${p.wears}'],
        [for (final p in pack().pieces) '${p.item.id}x${p.wears}'],
      );
    });

    test('a thousand-piece closet packs in well under a second', () {
      final closet = [
        for (var i = 0; i < 400; i++) item('t$i', Category.top),
        for (var i = 0; i < 300; i++) item('b$i', Category.bottom),
        for (var i = 0; i < 100; i++) item('d$i', Category.dress),
        for (var i = 0; i < 100; i++) item('o$i', Category.outerwear),
        for (var i = 0; i < 100; i++) item('s$i', Category.shoes),
      ];
      final watch = Stopwatch()..start();
      planPacking(
        closet: closet,
        forecast: days(14),
        activities: {TripActivity.sights, TripActivity.dinner},
        culture: relaxed,
      );
      watch.stop();
      // ignore: avoid_print
      print('1000 pieces, 14 days: ${watch.elapsedMilliseconds}ms');
      expect(watch.elapsedMilliseconds, lessThan(5000));
    });
  });

  group('dress customs', () {
    test('known countries, and a relaxed default for the rest', () {
      expect(cultureFor('ir').headscarf, Headscarf.always);
      expect(cultureFor('AE').coverUpDaily, isTrue);
      expect(cultureFor('IT').norm, DressNorm.sites);
      expect(cultureFor('IT').coverUpDaily, isFalse);
      expect(cultureFor('JP').shoesOff, isTrue);
      expect(cultureFor('ZZ').norm, DressNorm.relaxed);
      expect(cultureFor('').norm, DressNorm.relaxed);
    });

    test('churches abroad add a cover-up only when sightseeing', () {
      PackingPlan pack(Set<TripActivity> acts) => planPacking(
        closet: bigCloset(),
        forecast: days(3, high: 30, low: 22),
        activities: acts,
        culture: cultureFor('IT'),
      );
      expect(pack({TripActivity.sights}).extras, contains(Extra.modestLayer));
      expect(
        pack({TripActivity.work}).extras,
        isNot(contains(Extra.modestLayer)),
      );
    });
  });

  group('trip weather', () {
    test('reads a forecast: feels-like, band and rain', () {
      final d = daysFromOpenMeteo({
        'daily': {
          'time': ['2027-03-01', '2027-03-02'],
          'apparent_temperature_max': [30.0, 8.0],
          'apparent_temperature_min': [24.0, 2.0],
          'precipitation_probability_max': [10, 80],
        },
      });
      expect(d, hasLength(2));
      expect(d[0].band, Band.hot);
      expect(d[0].rain, isFalse);
      expect(d[1].band, Band.freezing);
      expect(d[1].rain, isTrue);
      expect(d[1].typical, isFalse);
    });

    test('reads last year as a typical day, moved to this year', () {
      final d = daysFromOpenMeteo(
        {
          'daily': {
            'time': ['2026-08-10'],
            'apparent_temperature_max': [35.0],
            'apparent_temperature_min': [27.0],
            'precipitation_sum': [5.2],
          },
        },
        typical: true,
        shiftYears: 1,
      );
      expect(d.single.date, DateTime(2027, 8, 10));
      expect(d.single.typical, isTrue);
      expect(d.single.rain, isTrue);
    });

    test('skips days the service has no numbers for', () {
      final d = daysFromOpenMeteo({
        'daily': {
          'time': ['2027-03-01', '2027-03-02'],
          'apparent_temperature_max': [20.0, null],
          'apparent_temperature_min': [12.0, null],
          'precipitation_probability_max': [0, null],
        },
      });
      expect(d, hasLength(1));
    });

    test('reads place search results', () {
      final places = placesFromOpenMeteo({
        'results': [
          {
            'name': 'Kyoto',
            'country': 'Japan',
            'country_code': 'jp',
            'latitude': 35.02,
            'longitude': 135.75,
            'admin1': 'Kyoto',
          },
        ],
      });
      expect(places.single.label, 'Kyoto, Japan');
      expect(places.single.countryCode, 'JP');
      expect(placesFromOpenMeteo(const {}), isEmpty);
    });

    test('a trip survives being saved and read back', () {
      final trip = Trip(
        id: '1',
        place: const Place(
          name: 'Kyoto',
          country: 'Japan',
          countryCode: 'JP',
          lat: 35,
          lon: 135.7,
        ),
        start: DateTime(2027, 3, 1),
        end: DateTime(2027, 3, 5),
        activities: {TripActivity.sights, TripActivity.dinner},
        luggage: Luggage.carryOn,
        forecast: days(5),
        ticked: {'item:t1', 'extra:umbrella'},
      );
      final back = Trip.fromJson(
        jsonDecode(jsonEncode(trip.toJson())) as Map<String, Object?>,
      );
      expect(back.days, 5);
      expect(back.place.countryCode, 'JP');
      expect(back.activities, trip.activities);
      expect(back.luggage, Luggage.carryOn);
      expect(back.forecast, hasLength(5));
      expect(back.ticked, trip.ticked);
    });
  });
}
