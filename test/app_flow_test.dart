import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dressa/closet/closet_item.dart';
import 'package:dressa/closet/closet_state.dart';
import 'package:dressa/closet/closet_store.dart';
import 'package:dressa/main.dart';
import 'package:dressa/mirror/mirror_state.dart';
import 'package:dressa/notify/morning_scheduler.dart';
import 'package:dressa/screens/trips_screen.dart';
import 'package:dressa/trips/forecast.dart';
import 'package:dressa/trips/packing.dart';
import 'package:dressa/trips/trip.dart';
import 'package:dressa/state/cycle_state.dart';
import 'package:dressa/state/inspiration_state.dart';
import 'package:dressa/state/profile_state.dart';
import 'package:dressa/state/style_state.dart';
import 'package:dressa/weather/weather.dart';

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGA'
  'hKmMIQAAAABJRU5ErkJggg==',
);

ClosetItem _item(String id, Category c, {Warmth warmth = Warmth.medium}) =>
    ClosetItem(
      id: id,
      category: c,
      warmth: warmth,
      formality: Formality.casual,
      color: 0xFF808080,
      createdAt: DateTime(2026),
    );

/// The real app on a phone-sized screen, with in-memory storage and a
/// fixed cold-day forecast instead of the network.
Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  String? name,
  List<ClosetItem> closet = const [],
}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final store = MemoryClosetStore();
  for (final i in closet) {
    await store.put(i, _png);
  }
  final container = ProviderContainer(
    overrides: [
      closetStoreProvider.overrideWithValue(store),
      styleStoreProvider.overrideWithValue(MemoryStyleStore()),
      inspirationStoreProvider.overrideWithValue(MemoryInspirationStore()),
      cycleStoreProvider.overrideWithValue(MemoryCycleStore()),
      profileStoreProvider.overrideWithValue(MemoryProfileStore(name)),
      weatherProvider.overrideWith(
        (ref) async => const Weather(feelsLike: 12, rain: false, windy: true),
      ),
      tripStoreProvider.overrideWithValue(MemoryTripStore()),
      morningSchedulerProvider.overrideWithValue(const NoScheduler()),
      // Yesterday, today and tomorrow: cold and dry.
      weekProvider.overrideWith(
        (ref) async => [
          for (var i = -1; i <= 1; i++)
            DayForecast(
              date: DateTime.now().add(Duration(days: i)),
              high: 14,
              low: 8,
              rain: false,
            ),
        ],
      ),
      // Trips: one known place, and a week of warm weather there.
      placeSearchProvider.overrideWithValue(
        (query, language) async => const [
          Place(
            name: 'Dubai',
            country: 'United Arab Emirates',
            countryCode: 'AE',
            lat: 25.2,
            lon: 55.3,
          ),
        ],
      ),
      dayFetcherProvider.overrideWithValue(
        (lat, lon, start, end) async => [
          for (var d = start; !d.isAfter(end); d = d.add(const Duration(days: 1)))
            DayForecast(date: d, high: 33, low: 26, rain: false),
        ],
      ),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const DressaApp()),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

Future<void> checkIn(WidgetTester tester) async {
  await tapText(tester, 'Soft');
  await tapText(tester, 'Work');
  await tapText(tester, 'Get me dressed');
}

void main() {
  setUpAll(() async {
    // Load the app's real fonts so layout in tests matches the phone.
    Future<void> load(String family, List<String> files) async {
      final loader = FontLoader(family);
      for (final f in files) {
        final bytes = File('assets/fonts/$f').readAsBytesSync();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
      await loader.load();
    }

    await load('BodoniModa', ['BodoniModa.ttf', 'BodoniModa-Italic.ttf']);
    await load('IBMPlexSansArabic', [
      'IBMPlexSansArabic-Regular.ttf',
      'IBMPlexSansArabic-Medium.ttf',
    ]);
  });

  testWidgets('first run asks for a name, then opens on Today', (tester) async {
    final container = await pumpApp(tester);
    expect(find.text('What should we call you?'), findsOneWidget);
    expect(find.text('How do you want to feel?'), findsNothing);

    await tester.enterText(find.byType(TextField), '  Sara ');
    await tester.pumpAndSettle();
    await tapText(tester, 'Open my wardrobe');

    expect(container.read(profileProvider), 'Sara');
    expect(find.textContaining(', Sara'), findsOneWidget);
    expect(find.text('How do you want to feel?'), findsOneWidget);
    // The weather card: the number, the kind of day, and the wind.
    expect(find.text('12°'), findsOneWidget);
    expect(find.text('A layers day'), findsOneWidget);
    expect(find.text('Windy'), findsOneWidget);
  });

  testWidgets('a blank name does not get past the welcome screen', (
    tester,
  ) async {
    final container = await pumpApp(tester);
    await tester.enterText(find.byType(TextField), '   ');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open my wardrobe'));
    await tester.pumpAndSettle();
    expect(container.read(profileProvider), isNull);
    expect(find.text('What should we call you?'), findsOneWidget);
  });

  testWidgets('check-in reveals one question at a time', (tester) async {
    await pumpApp(tester, name: 'Sara');
    expect(find.text('Where are you going?'), findsNothing);
    await tapText(tester, 'Soft');
    expect(find.text('Where are you going?'), findsOneWidget);
    expect(find.text('Get me dressed'), findsNothing);
    await tapText(tester, 'Work');
    expect(find.text('A colour direction?'), findsOneWidget);
    await tapText(tester, 'Get me dressed');
    expect(find.text('Soft · Work'), findsOneWidget);
    expect(find.text('Your outfit will hang here'), findsOneWidget);

    await tapText(tester, 'Change');
    expect(find.text('How do you want to feel?'), findsOneWidget);
  });

  testWidgets('with a closet: suggest, wear, change mind', (tester) async {
    final container = await pumpApp(
      tester,
      name: 'Sara',
      closet: [
        _item('t1', Category.top),
        _item('t2', Category.top),
        _item('b1', Category.bottom),
        _item('coat', Category.outerwear, warmth: Warmth.warm),
      ],
    );
    await checkIn(tester);

    // 12 degrees is a layers day, so the coat is in the look.
    expect(find.textContaining('Layered'), findsOneWidget);
    expect(find.text('Show another'), findsOneWidget);

    await tapText(tester, 'Wearing this');
    expect(find.text('Wearing it today'), findsOneWidget);
    final worn = container.read(styleProvider).wornOn(DateTime.now())!;
    expect(worn, containsAll(['coat', 'b1']));
    expect(container.read(styleProvider).profile.weights, isNotEmpty);

    await tapText(tester, 'Changed my mind');
    expect(find.text('Wearing this'), findsOneWidget);
    expect(container.read(styleProvider).wornOn(DateTime.now()), isNull);
  });

  testWidgets('a closet with only tops says what is missing', (tester) async {
    await pumpApp(tester, name: 'Sara', closet: [_item('t1', Category.top)]);
    await checkIn(tester);
    expect(find.text('Almost there'), findsOneWidget);
  });

  testWidgets('closet lists pieces; a piece can be retagged and removed', (
    tester,
  ) async {
    final container = await pumpApp(
      tester,
      name: 'Sara',
      closet: [_item('t1', Category.top), _item('b1', Category.bottom)],
    );
    await tapText(tester, 'Closet');
    expect(find.text('Your wardrobe'), findsOneWidget);
    expect(find.text('2 pieces'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Top, Medium, Casual'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Dressy');
    expect(
      container.read(closetProvider).firstWhere((i) => i.id == 't1').formality,
      Formality.dressy,
    );

    await tapText(tester, 'Remove from closet');
    expect(find.text('1 piece'), findsOneWidget);
    expect(container.read(closetProvider).map((i) => i.id), ['b1']);
  });

  testWidgets('shop tab lists what the closet is missing', (tester) async {
    await pumpApp(
      tester,
      name: 'Sara',
      closet: [
        for (var i = 0; i < 3; i++) _item('t$i', Category.top),
        _item('b', Category.bottom),
      ],
    );
    await tapText(tester, 'Shop');
    expect(find.text('Worth buying'), findsOneWidget);
    expect(find.text('Another bottom'), findsOneWidget);
    expect(find.text('3 new outfits'), findsOneWidget);
  });

  testWidgets('mirror: tapping a tray piece puts it on and takes it off', (
    tester,
  ) async {
    final container = await pumpApp(
      tester,
      name: 'Sara',
      closet: [_item('t1', Category.top), _item('b1', Category.bottom)],
    );
    await tapText(tester, 'Mirror');
    expect(find.textContaining('Turn on the camera'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Top'));
    await tester.pumpAndSettle();
    expect(container.read(mirrorProvider).isWearing('t1'), isTrue);
    expect(find.byTooltip('Take everything off'), findsOneWidget);

    await tester.tap(find.byTooltip('Take everything off'));
    await tester.pumpAndSettle();
    expect(container.read(mirrorProvider).wearing, isEmpty);
  });

  testWidgets('profile: style tags and the cycle switch', (tester) async {
    final container = await pumpApp(tester, name: 'Sara');
    await tester.tap(find.bySemanticsLabel('Your profile'));
    await tester.pumpAndSettle();
    expect(find.text('Your style'), findsOneWidget);

    await tapText(tester, 'Classic');
    expect(container.read(inspirationProvider).tags, hasLength(1));

    expect(find.text('Last period started'), findsNothing);
    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.text('Last period started'), findsOneWidget);
    await tapText(tester, 'Today');
    expect(find.textContaining('Period phase, day 1'), findsOneWidget);
    expect(container.read(cycleProvider).enabled, isTrue);

    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(container.read(cycleProvider).lastPeriodStart, isNull);
  });

  testWidgets('morning pick: one tap dresses her, before any question', (
    tester,
  ) async {
    final container = await pumpApp(
      tester,
      name: 'Sara',
      closet: [
        _item('t1', Category.top),
        _item('b1', Category.bottom),
        _item('coat', Category.outerwear, warmth: Warmth.warm),
      ],
    );
    // The questions are still there; the pick sits above them.
    expect(find.text("This morning's pick"), findsOneWidget);
    expect(find.text('How do you want to feel?'), findsOneWidget);

    await tapText(tester, 'Wearing this');
    final today = DateTime.now();
    expect(
      container.read(styleProvider).wornOn(today),
      containsAll(['t1', 'b1', 'coat']),
    );
    // The pick gives way to the logged look.
    expect(find.text("This morning's pick"), findsNothing);
    expect(find.text("Today's look. Noted for next time."), findsOneWidget);
    // The day and what it was for are remembered as a habit.
    final weights = container.read(styleProvider).profile.weights;
    expect(weights.keys.where((k) => k.startsWith('habit:')), hasLength(1));

    await tapText(tester, 'Changed my mind');
    expect(find.text("This morning's pick"), findsOneWidget);
  });

  testWidgets('no morning pick without a closet', (tester) async {
    await pumpApp(tester, name: 'Sara');
    expect(find.text("This morning's pick"), findsNothing);
  });

  testWidgets('see it on me: an outfit goes to the mirror', (tester) async {
    final container = await pumpApp(
      tester,
      name: 'Sara',
      closet: [_item('t1', Category.top), _item('b1', Category.bottom)],
    );
    await checkIn(tester);
    await tester.ensureVisible(find.text('See it on me'));
    await tapText(tester, 'See it on me');
    final mirror = container.read(mirrorProvider);
    expect(mirror.isWearing('t1'), isTrue);
    expect(mirror.isWearing('b1'), isTrue);
    // And the Mirror tab is showing.
    expect(find.byTooltip('Take everything off'), findsOneWidget);
  });

  testWidgets('a piece can be tagged as covering up', (tester) async {
    final container = await pumpApp(
      tester,
      name: 'Sara',
      closet: [_item('t1', Category.top), _item('s1', Category.shoes)],
    );
    await tapText(tester, 'Closet');
    await tester.tap(find.bySemanticsLabel('Top, Medium, Casual'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Covers shoulders and knees'));
    await tapText(tester, 'Covers shoulders and knees');
    expect(container.read(closetProvider).first.coverage, Coverage.covered);
  });

  testWidgets('trips: plan a trip and get a packed suitcase', (tester) async {
    final container = await pumpApp(
      tester,
      name: 'Sara',
      closet: [
        _item('t1', Category.top, warmth: Warmth.light),
        _item('t2', Category.top, warmth: Warmth.light),
        _item('b1', Category.bottom, warmth: Warmth.light),
        _item('s1', Category.shoes),
      ],
    );
    await tapText(tester, 'Trips');
    expect(find.text('Going somewhere?'), findsOneWidget);
    await tapText(tester, 'Plan a trip');

    // Nothing to pack until there is a place and dates.
    FilledButton pack() => tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Pack my bag'),
    );
    expect(pack().onPressed, isNull);
    expect(find.text('Choose dates'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // The same form with dates already chosen (the date picker is the
    // platform's own and is not driven here).
    final start = DateTime.now().add(const Duration(days: 3));
    Navigator.of(tester.element(find.text('Going somewhere?'))).push(
      MaterialPageRoute<void>(
        builder: (_) => TripForm(
          initialDates: DateTimeRange(
            start: start,
            end: start.add(const Duration(days: 4)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(pack().onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'Dub');
    // The search waits a moment after typing stops.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tapText(tester, 'Dubai');
    expect(pack().onPressed, isNotNull);

    await tester.ensureVisible(find.text('Beach'));
    await tapText(tester, 'Beach');
    await tester.ensureVisible(find.text('Cabin bag'));
    await tapText(tester, 'Cabin bag');
    await tester.ensureVisible(find.text('Pack my bag'));
    await tapText(tester, 'Pack my bag');

    final trip = container.read(tripsProvider).single;
    expect(trip.place.countryCode, 'AE');
    expect(trip.activities, {TripActivity.sights, TripActivity.beach});
    expect(trip.luggage, Luggage.carryOn);
    expect(trip.forecast, isNotEmpty);

    // The trip page: customs for the country, the suitcase, the extras.
    expect(find.text('Dubai'), findsOneWidget);
    expect(
      find.text('Covered shoulders and knees are the norm in public.'),
      findsOneWidget,
    );
    expect(find.text('Your suitcase'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('A light scarf to cover your hair'),
      300,
      // The page's own list, not the sideways strips inside it.
      scrollable: find
          .descendant(
            of: find.byType(TripScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('A light scarf to cover your hair'), findsOneWidget);

    // Ticking something off is remembered.
    await tapText(tester, 'A light scarf to cover your hair');
    expect(
      container.read(tripsProvider).single.ticked,
      contains('extra:headscarf'),
    );

    // Back on the tab, the trip is listed.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Dubai'), findsOneWidget);
    expect(find.text('Going somewhere?'), findsNothing);
  });

  test('a trip whose weather cannot be reached can be tried again', () async {
    var fail = true;
    final scoped = ProviderContainer(
      overrides: [
        closetStoreProvider.overrideWithValue(MemoryClosetStore()),
        styleStoreProvider.overrideWithValue(MemoryStyleStore()),
        inspirationStoreProvider.overrideWithValue(MemoryInspirationStore()),
        tripStoreProvider.overrideWithValue(MemoryTripStore()),
        dayFetcherProvider.overrideWithValue((lat, lon, start, end) async {
          if (fail) throw Exception('offline');
          return [DayForecast(date: start, high: 20, low: 12, rain: false)];
        }),
      ],
    );
    addTearDown(scoped.dispose);
    final trips = scoped.read(tripsProvider.notifier);
    await trips.add(
      Trip(
        id: 'x',
        place: const Place(
          name: 'Rome',
          country: 'Italy',
          countryCode: 'IT',
          lat: 41.9,
          lon: 12.5,
        ),
        start: DateTime(2027, 5, 1),
        end: DateTime(2027, 5, 1),
        activities: const {TripActivity.sights},
        luggage: Luggage.checked,
      ),
    );
    expect(scoped.read(tripWeatherFailedProvider), contains('x'));
    expect(scoped.read(packingPlanProvider('x')), isNull);

    fail = false;
    expect(await trips.refreshWeather('x'), isTrue);
    expect(scoped.read(tripWeatherFailedProvider), isEmpty);
    expect(scoped.read(packingPlanProvider('x')), isNotNull);
  });
}
