import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../closet/add_piece.dart';
import '../closet/closet_item.dart';
import '../l10n/strings.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../trips/forecast.dart';
import '../trips/packing.dart';
import '../trips/trip.dart';
import '../weather/weather.dart';
import '../widgets/empty_state.dart';

/// Looks up places by name. Swapped out in tests.
final placeSearchProvider =
    Provider<Future<List<Place>> Function(String query, String language)>(
      (ref) => (query, language) => searchPlaces(query, language: language),
    );

/// The Trips tab: her trips, soonest first, each opening its suitcase.
class TripsScreen extends ConsumerWidget {
  const TripsScreen({super.key});

  void _plan(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const TripForm()),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    final trips = ref.watch(tripsProvider);

    if (trips.isEmpty) {
      return SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppMetrics.gutter),
            child: EmptyState(
              title: context.s.tripsEmpty,
              body: context.s.tripsEmptyBody,
              actionLabel: context.s.planTrip,
              onAction: () => _plan(context),
            ),
          ),
        ),
      );
    }

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppMetrics.gutter),
        children: [
          Text(context.s.tripsTitle, style: t.headlineLarge),
          const SizedBox(height: 20),
          for (final trip in trips) ...[
            Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => TripScreen(id: trip.id),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(trip.place.name, style: t.headlineMedium),
                            const SizedBox(height: 4),
                            Text(
                              '${context.s.dateRange(trip.start, trip.end)} · '
                              '${context.s.luggage(trip.luggage)}',
                              style: t.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.luggage_outlined, color: c.inkFaint),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _plan(context),
            icon: const Icon(Icons.add, size: 18),
            label: Text(context.s.planTrip),
          ),
        ],
      ),
    );
  }
}

/// Where, when, what for and which bag: four questions, then the bag is
/// packed.
class TripForm extends ConsumerStatefulWidget {
  const TripForm({super.key, this.initialDates});

  /// Dates to start with, instead of none.
  final DateTimeRange? initialDates;

  @override
  ConsumerState<TripForm> createState() => _TripFormState();
}

class _TripFormState extends ConsumerState<TripForm> {
  final _query = TextEditingController();
  Timer? _debounce;
  int _searchId = 0;
  List<Place>? _results;
  bool _searching = false, _failed = false;

  Place? _place;
  late DateTimeRange? _dates = widget.initialDates;
  final _activities = <TripActivity>{TripActivity.sights};
  Luggage _luggage = Luggage.checked;

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  /// Searches a moment after she stops typing, and ignores answers that
  /// come back after a newer search has started.
  void _onQuery(String text) {
    _debounce?.cancel();
    setState(() {
      _place = null;
      _failed = false;
    });
    if (text.trim().length < 2) {
      setState(() => _results = null);
      return;
    }
    final language = Localizations.localeOf(context).languageCode;
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      final id = ++_searchId;
      setState(() => _searching = true);
      try {
        final found = await ref.read(placeSearchProvider)(text, language);
        if (!mounted || id != _searchId) return;
        setState(() => _results = found);
      } catch (_) {
        if (!mounted || id != _searchId) return;
        setState(() {
          _results = null;
          _failed = true;
        });
      } finally {
        if (mounted && id == _searchId) setState(() => _searching = false);
      }
    });
  }

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      initialDateRange: _dates,
    );
    if (picked != null) setState(() => _dates = picked);
  }

  Future<void> _save() async {
    final place = _place!, dates = _dates!;
    final trip = Trip(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      place: place,
      start: dates.start,
      end: dates.end,
      activities: {..._activities},
      luggage: _luggage,
    );
    final navigator = Navigator.of(context);
    // Shown at once; the weather arrives on the trip's own page.
    unawaited(ref.read(tripsProvider.notifier).add(trip));
    navigator.pushReplacement(
      MaterialPageRoute<void>(builder: (_) => TripScreen(id: trip.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    final results = _results;

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 12),
      child: Text(text, style: t.headlineSmall),
    );

    return Scaffold(
      appBar: AppBar(title: Text(context.s.planTrip)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppMetrics.gutter,
            0,
            AppMetrics.gutter,
            AppMetrics.gutter,
          ),
          children: [
            heading(context.s.whereTo),
            TextField(
              controller: _query,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: context.s.cityHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searching
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : _place != null
                    ? Icon(
                        Icons.check_circle,
                        color: Theme.of(context).colorScheme.primary,
                      )
                    : null,
              ),
              onChanged: _onQuery,
            ),
            if (_failed)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(context.s.searchFailed, style: t.bodySmall),
              )
            else if (_place == null && results != null)
              if (results.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(context.s.noPlaces, style: t.bodySmall),
                )
              else
                for (final p in results)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.place_outlined, color: c.inkFaint),
                    title: Text(p.name, style: t.titleMedium),
                    subtitle: Text(
                      [
                        if (p.region != null && p.region != p.name) p.region!,
                        p.country,
                      ].where((s) => s.isNotEmpty).join(', '),
                    ),
                    onTap: () {
                      FocusScope.of(context).unfocus();
                      setState(() {
                        _place = p;
                        _query.text = p.label;
                      });
                    },
                  ),
            heading(context.s.whenQ),
            OutlinedButton.icon(
              onPressed: _pickDates,
              icon: const Icon(Icons.calendar_today_outlined, size: 18),
              label: Text(
                _dates == null
                    ? context.s.pickDates
                    : context.s.dateRange(_dates!.start, _dates!.end),
              ),
            ),
            heading(context.s.whatFor),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in TripActivity.values)
                  ChoiceChip(
                    label: Text(context.s.tripActivity(a)),
                    selected: _activities.contains(a),
                    onSelected: (on) => setState(
                      () => on ? _activities.add(a) : _activities.remove(a),
                    ),
                  ),
              ],
            ),
            heading(context.s.whichBag),
            Wrap(
              spacing: 8,
              children: [
                for (final l in Luggage.values)
                  ChoiceChip(
                    label: Text(context.s.luggage(l)),
                    selected: _luggage == l,
                    onSelected: (_) => setState(() => _luggage = l),
                  ),
              ],
            ),
            const SizedBox(height: 36),
            FilledButton(
              onPressed: _place == null || _dates == null ? null : _save,
              child: Text(context.s.packMyBag),
            ),
          ],
        ),
      ),
    );
  }
}

/// One trip: the weather there, how people dress, the packed suitcase
/// with a tick for each thing, and the outfit for each day.
class TripScreen extends ConsumerStatefulWidget {
  const TripScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<TripScreen> createState() => _TripScreenState();
}

class _TripScreenState extends ConsumerState<TripScreen> {
  bool _retrying = false;

  Future<void> _retry() async {
    setState(() => _retrying = true);
    await ref.read(tripsProvider.notifier).refreshWeather(widget.id);
    if (mounted) setState(() => _retrying = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    final primary = Theme.of(context).colorScheme.primary;
    final trip = ref.watch(
      tripsProvider.select(
        (ts) => ts.where((x) => x.id == widget.id).firstOrNull,
      ),
    );
    if (trip == null) return const Scaffold(body: SizedBox.shrink());
    final plan = ref.watch(packingPlanProvider(widget.id));
    final failed = ref.watch(
      tripWeatherFailedProvider.select((f) => f.contains(widget.id)),
    );
    final notifier = ref.read(tripsProvider.notifier);

    Widget section(String title) => Padding(
      padding: const EdgeInsets.only(top: 32, bottom: 12),
      child: Text(title, style: t.headlineSmall),
    );

    Widget tick(String key, Widget leading, String label, {String? trailing}) {
      final done = trip.ticked.contains(key);
      return Semantics(
        checked: done,
        button: true,
        child: InkWell(
          onTap: () => notifier.toggleTick(trip.id, key),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                leading,
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: t.bodyLarge!.copyWith(
                      color: done ? c.inkFaint : c.ink,
                      decoration: done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
                if (trailing != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 10),
                    child: Text(trailing, style: t.bodySmall),
                  ),
                Icon(
                  done ? Icons.check_circle : Icons.circle_outlined,
                  color: done ? primary : c.hairline,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final body = <Widget>[
      Text(trip.place.name, style: t.displaySmall),
      const SizedBox(height: 4),
      Text(
        [
          if (trip.place.country.isNotEmpty) trip.place.country,
          context.s.dateRange(trip.start, trip.end),
          context.s.days(trip.days),
        ].join(' · '),
        style: t.bodyMedium,
      ),
    ];

    if (plan == null) {
      // Either still fetching (a trip is saved before its weather comes
      // back) or the fetch failed.
      body.addAll([
        const SizedBox(height: 40),
        if (_retrying || !failed)
          Row(
            children: [
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(context.s.fetchingWeather, style: t.bodyMedium),
              ),
            ],
          )
        else ...[
          Text(context.s.weatherFailed, style: t.bodyMedium),
          const SizedBox(height: 16),
          OutlinedButton(onPressed: _retry, child: Text(context.s.retry)),
        ],
      ]);
    } else {
      final packedKeys = [
        for (final p in plan.pieces) 'item:${p.item.id}',
        for (final e in plan.extras.keys) 'extra:${e.name}',
      ];
      final done = packedKeys.where(trip.ticked.contains).length;
      final typical = trip.forecast.any((d) => d.typical);

      body.addAll([
        const SizedBox(height: 20),
        _WeatherStrip(days: trip.forecast),
        if (typical)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(context.s.typicalNote, style: t.bodySmall),
          ),

        // How people dress there.
        section(context.s.customsTitle),
        for (final line in context.s.cultureNotes(plan.culture))
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(line, style: t.bodyLarge),
          ),
        Text(
          context.s.customsDisclaimer,
          style: t.bodySmall!.copyWith(color: c.inkFaint),
        ),

        // The suitcase.
        section(context.s.suitcase),
        _Suitcase(plan: plan, luggage: trip.luggage),
        const SizedBox(height: 10),
        Text(
          '${context.s.bagFill((plan.fill * 100).round(), trip.luggage)} · '
          '${context.s.packedCount(done, packedKeys.length)}',
          style: t.bodySmall,
        ),
        if (plan.washes > 0)
          Text(context.s.washNote(plan.washes), style: t.bodySmall),
        for (final e in plan.shortfalls.entries)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 18, color: primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.s.shortfall(e.key, e.value),
                    style: t.bodyMedium!.copyWith(color: c.ink),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        for (final p in plan.pieces)
          tick(
            'item:${p.item.id}',
            PiecePhoto(
              id: p.item.id,
              width: 44,
              height: 56,
              contain: p.item.cutOut,
            ),
            p.wearOnTheWay
                ? '${context.s.pieceName(p.item)} · ${context.s.wearOnWay}'
                : context.s.pieceName(p.item),
            trailing: context.s.wornTimes(p.wears),
          ),

        section(context.s.alsoPack),
        for (final e in plan.extras.entries)
          tick(
            'extra:${e.key.name}',
            SizedBox(
              width: 44,
              child: Icon(_extraIcon(e.key), color: c.inkSoft, size: 22),
            ),
            context.s.extra(e.key, e.value),
          ),

        // Day by day.
        section(context.s.dayByDay),
        for (final d in plan.days) _DayCard(day: d),
      ]);
    }

    body.addAll([
      const SizedBox(height: 24),
      Center(
        child: TextButton(
          onPressed: () {
            Navigator.of(context).pop();
            notifier.remove(trip.id);
          },
          child: Text(context.s.removeTrip),
        ),
      ),
    ]);

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppMetrics.gutter,
            0,
            AppMetrics.gutter,
            AppMetrics.gutter,
          ),
          children: body,
        ),
      ),
    );
  }
}

IconData _extraIcon(Extra e) => switch (e) {
  Extra.umbrella => Icons.umbrella_outlined,
  Extra.swimwear || Extra.beachCoverUp => Icons.pool_outlined,
  Extra.sunHat || Extra.sunglasses => Icons.wb_sunny_outlined,
  Extra.warmAccessories || Extra.thermalLayer => Icons.ac_unit,
  Extra.sleepwear => Icons.bedtime_outlined,
  Extra.slipOnShoes || Extra.walkingShoes => Icons.directions_walk,
  Extra.headscarf || Extra.modestLayer => Icons.checkroom_outlined,
  Extra.underwear || Extra.socks => Icons.inventory_2_outlined,
};

IconData _bandIcon(DayForecast d) => d.rain
    ? Icons.umbrella_outlined
    : switch (d.band) {
        // A snowflake only when it is truly cold; a cool day is a cloud.
        Band.freezing => Icons.ac_unit,
        Band.cold || Band.mild => Icons.cloud_outlined,
        Band.warm || Band.hot => Icons.wb_sunny_outlined,
      };

/// One column per day: the date, an icon, and the high and low.
class _WeatherStrip extends StatelessWidget {
  const _WeatherStrip({required this.days});

  final List<DayForecast> days;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    return SizedBox(
      height: 92,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: days.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final d = days[i];
          return Container(
            width: 72,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(context.s.shortDate(d.date), style: t.labelSmall),
                Icon(_bandIcon(d), size: 20, color: c.inkSoft),
                Text(
                  context.s.dayTemp(d),
                  style: t.labelMedium,
                  textDirection: TextDirection.ltr,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// The packed pieces laid out inside a suitcase: a handle, a shell, and
/// the pieces in rows the way they would be folded in. A bar along the
/// bottom shows how full it is.
class _Suitcase extends StatelessWidget {
  const _Suitcase({required this.plan, required this.luggage});

  final PackingPlan plan;
  final Luggage luggage;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final primary = Theme.of(context).colorScheme.primary;
    final over = plan.fill > 1;
    final inside = [
      for (final p in plan.pieces)
        if (!p.wearOnTheWay) p,
    ];
    return Column(
      children: [
        // Handle.
        Container(
          width: 84,
          height: 16,
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: c.metal, width: 3),
              left: BorderSide(color: c.metal, width: 3),
              right: BorderSide(color: c.metal, width: 3),
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(AppMetrics.cardRadius),
            border: Border.all(color: c.metal, width: 2),
          ),
          child: Column(
            children: [
              if (inside.isEmpty)
                const SizedBox(height: 60)
              else
                Wrap(
                  spacing: 10,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final p in inside)
                      _Packed(item: p.item, wears: p.wears),
                  ],
                ),
              const SizedBox(height: 16),
              // How full.
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: plan.fill.clamp(0, 1).toDouble(),
                  minHeight: 6,
                  backgroundColor: c.hairline,
                  color: over ? Theme.of(context).colorScheme.error : primary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Packed extends StatelessWidget {
  const _Packed({required this.item, required this.wears});

  final ClosetItem item;
  final int wears;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    return SizedBox(
      width: 62,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          PiecePhoto(id: item.id, width: 62, height: 78, contain: item.cutOut),
          if (wears > 1)
            PositionedDirectional(
              end: -4,
              top: -4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: c.ink,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  context.s.wornTimes(wears),
                  style: t.labelSmall!.copyWith(color: c.surface),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({required this.day});

  final PackedDay day;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    final f = day.forecast;

    Widget look(PackedLook l, {String? label}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label == null
              ? context.s.tripActivity(l.activity)
              : '$label · ${context.s.tripActivity(l.activity)}',
          style: t.labelMedium!.copyWith(color: c.inkFaint),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 76,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: l.outfit.pieces.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final p = l.outfit.pieces[i];
              return Semantics(
                label: context.s.pieceName(p),
                child: PiecePhoto(
                  id: p.id,
                  width: 58,
                  height: 76,
                  contain: p.cutOut,
                ),
              );
            },
          ),
        ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.s.dateLine(f.date),
                      style: t.titleMedium,
                    ),
                  ),
                  Icon(_bandIcon(f), size: 18, color: c.inkSoft),
                  const SizedBox(width: 6),
                  Text(
                    context.s.dayTemp(f),
                    style: t.bodySmall,
                    textDirection: TextDirection.ltr,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (day.day == null)
                Text(context.s.noLookForDay, style: t.bodyMedium)
              else
                look(day.day!),
              if (day.evening != null) ...[
                const SizedBox(height: 14),
                look(day.evening!, label: context.s.evening),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
