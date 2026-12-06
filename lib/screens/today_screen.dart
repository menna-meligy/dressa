import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../closet/closet_item.dart';
import '../closet/closet_state.dart';
import '../engine/cycle.dart';
import '../engine/outfit_engine.dart';
import '../state/check_in.dart';
import '../state/cycle_state.dart';
import '../state/inspiration_state.dart';
import '../state/profile_state.dart';
import '../state/style_state.dart';
import '../theme/mood.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../weather/weather.dart';
import '../widgets/empty_state.dart';
import '../widgets/outfit_layout.dart';
import '../engine/morning_brief.dart';
import '../notify/morning_sync.dart';
import '../widgets/wordmark.dart';
import '../l10n/strings.dart';

/// The home tab: greeting, the three morning questions, then the outfit.
class TodayScreen extends ConsumerWidget {
  const TodayScreen({
    super.key,
    required this.onOpenCloset,
    this.onAvatar,
    this.onTryOn,
  });

  final VoidCallback onOpenCloset;
  final VoidCallback? onAvatar;

  /// Shows an outfit on her in the Mirror.
  final void Function(Outfit)? onTryOn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final primary = Theme.of(context).colorScheme.primary;
    final name = ref.watch(profileProvider) ?? '';
    final checkIn = ref.watch(checkInProvider);
    final now = DateTime.now();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppMetrics.gutter),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Wordmark(size: 22),
              Semantics(
                // Its own node, so it isn't merged with the label beside it.
                container: true,
                button: true,
                label: context.s.yourProfile,
                // Announce the button once, not the initial inside it.
                excludeSemantics: true,
                onTap: onAvatar,
                child: InkResponse(
                  onTap: onAvatar,
                  radius: 24,
                  child: Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: c.hairline),
                    ),
                    child: Text(
                      name.isEmpty ? '' : name.characters.first.toUpperCase(),
                      style: t.labelMedium!.copyWith(color: primary),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Text(context.s.greeting(now, name), style: t.displaySmall),
          const SizedBox(height: 4),
          Text(context.s.dateLine(now), style: t.bodyMedium),
          const SizedBox(height: 20),
          _WeatherCard(mood: checkIn.mood),
          const SizedBox(height: 28),
          if (!checkIn.done) ...[
            _MorningPick(onTryOn: onTryOn),
            const _WornToday(),
          ],
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            switchInCurve: Curves.easeOut,
            child: checkIn.done
                ? _Dressed(
                    key: const ValueKey('dressed'),
                    checkIn: checkIn,
                    onOpenCloset: onOpenCloset,
                    onTryOn: onTryOn,
                  )
                : _Questions(
                    key: const ValueKey('questions'),
                    checkIn: checkIn,
                  ),
          ),
        ],
      ),
    );
  }
}

/// The three questions. Each appears once the one before is answered, so
/// the screen never asks for more than one decision at a time.
class _Questions extends ConsumerWidget {
  const _Questions({super.key, required this.checkIn});

  final CheckIn checkIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(checkInProvider.notifier);
    final t = Theme.of(context).textTheme;

    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      alignment: Alignment.topCenter,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Question(
            title: context.s.qFeel,
            child: _Chips(
              children: [
                for (final m in Mood.values)
                  ChoiceChip(
                    label: Text(context.s.mood(m)),
                    selected: checkIn.mood == m,
                    onSelected: (on) => notifier.setMood(on ? m : null),
                  ),
              ],
            ),
          ),
          if (checkIn.mood != null)
            _Question(
              title: context.s.qWhere,
              child: _Chips(
                children: [
                  for (final o in Occasion.values)
                    ChoiceChip(
                      label: Text(context.s.occasion(o)),
                      selected: checkIn.occasion == o,
                      onSelected: (on) => notifier.setOccasion(on ? o : null),
                    ),
                ],
              ),
            ),
          if (checkIn.canFinish) ...[
            _Question(
              title: context.s.qColour,
              hint: context.s.optional,
              child: _Chips(
                children: [
                  for (final p in PaletteChoice.values)
                    ChoiceChip(
                      avatar: _Swatches(p.swatches),
                      label: Text(context.s.palette(p)),
                      selected: checkIn.palette == p,
                      onSelected: (on) => notifier.setPalette(on ? p : null),
                    ),
                ],
              ),
            ),
            FilledButton(
              onPressed: notifier.finish,
              child: Text(context.s.getMeDressed),
            ),
          ] else
            Text(
              checkIn.mood == null ? context.s.threeTaps : context.s.oneMoreTap,
              style: t.bodySmall,
            ),
        ],
      ),
    );
  }
}

/// After the check-in: a one-line summary, then today's outfit.
class _Dressed extends ConsumerStatefulWidget {
  const _Dressed({
    super.key,
    required this.checkIn,
    required this.onOpenCloset,
    this.onTryOn,
  });

  final CheckIn checkIn;
  final VoidCallback onOpenCloset;
  final void Function(Outfit)? onTryOn;

  @override
  ConsumerState<_Dressed> createState() => _DressedState();
}

class _DressedState extends ConsumerState<_Dressed> {
  int _shown = 0;

  // Suggestions are worked out once per closet-and-request and then held,
  // so feedback given while browsing doesn't reshuffle the looks under
  // her finger. What she teaches the app takes effect from the next set.
  String? _memoKey;
  List<Outfit> _outfits = const [];

  List<Outfit> _suggest(
    List<ClosetItem> closet,
    OutfitRequest r,
    CyclePhase? phase,
  ) {
    final key = [
      r.mood?.name,
      r.occasion.name,
      r.palette?.name,
      r.band.name,
      r.rain,
      for (final i in closet) i.id,
      phase?.name,
    ].join(',');
    if (key != _memoKey) {
      final style = ref.read(styleProvider);
      // Starting taste plus this week's small cycle leaning, if she has
      // turned that on.
      final seed = mergeWeights([
        ref.read(inspirationProvider).seed,
        cycleLeaning(phase),
      ]);
      _memoKey = key;
      _shown = 0;
      _outfits = suggestOutfits(
        closet,
        r,
        profile: style.profile.withSeed(seed),
        recentlyWorn: style.recentlyWorn(DateTime.now()),
      );
    }
    return _outfits;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final checkIn = widget.checkIn;
    final closet = ref.watch(closetProvider);
    final weather = ref.watch(weatherProvider);
    final today = DateTime.now();
    final phase = ref.watch(cycleProvider.select((c) => c.phaseOn(today)));
    final wornIds = ref.watch(styleProvider.select((s) => s.wornOn(today)));
    final summary = [
      context.s.mood(checkIn.mood!),
      context.s.occasion(checkIn.occasion!),
      if (checkIn.palette != null) context.s.palette(checkIn.palette!),
    ].join(' · ');

    Widget look(List<ClosetItem> pieces, String line, Widget actions) => Column(
      children: [
        OutfitLayout(pieces: pieces),
        const SizedBox(height: 20),
        Text(line, style: t.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: 20),
        actions,
      ],
    );

    // Pieces already logged for today that are still in the closet.
    final worn = wornIds == null
        ? const <ClosetItem>[]
        : [for (final id in wornIds) ...closet.where((i) => i.id == id)];

    final Widget body;
    if (closet.isEmpty) {
      body = EmptyState(
        title: context.s.outfitHere,
        body: context.s.outfitHereBody,
        actionLabel: context.s.addFirstPieces,
        onAction: widget.onOpenCloset,
      );
    } else if (worn.isNotEmpty) {
      body = look(
        worn,
        context.s.todaysLookNoted,
        Column(
          children: [
            FilledButton(onPressed: null, child: Text(context.s.wearingToday)),
            TextButton(
              onPressed: () => ref.read(styleProvider.notifier).unwear(today),
              child: Text(context.s.changedMind),
            ),
          ],
        ),
      );
    } else if (weather.isLoading) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    } else {
      // Without weather the engine dresses for a mild, dry day.
      final w = weather.value;
      final request = OutfitRequest(
        mood: checkIn.mood!,
        occasion: checkIn.occasion!,
        palette: checkIn.palette,
        band: w == null ? Band.mild : bandFor(w.feelsLike, mood: checkIn.mood),
        rain: w?.rain ?? false,
      );
      final outfits = _suggest(closet, request, phase);
      if (outfits.isEmpty) {
        body = EmptyState(
          title: context.s.almostThere,
          body: context.s.almostThereBody,
          actionLabel: context.s.openCloset,
          onAction: widget.onOpenCloset,
        );
      } else {
        final outfit = outfits[_shown % outfits.length];
        final style = ref.read(styleProvider.notifier);
        body = look(
          outfit.pieces,
          context.s.stylingLine(outfit, request),
          Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: () => style.wore(
                        outfit,
                        request.mood,
                        today,
                        occasion: request.occasion.name,
                      ),
                      child: Text(context.s.wearingThis),
                    ),
                  ),
                  if (outfits.length > 1) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          style.skipped(outfit, request.mood!);
                          setState(() => _shown++);
                        },
                        child: Text(context.s.showAnother),
                      ),
                    ),
                  ],
                ],
              ),
              if (widget.onTryOn != null)
                TextButton.icon(
                  onPressed: () => widget.onTryOn!(outfit),
                  icon: const Icon(Icons.camera_alt_outlined, size: 18),
                  label: Text(context.s.seeOnMe),
                ),
            ],
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(summary, style: t.titleSmall)),
            TextButton(
              onPressed: ref.read(checkInProvider.notifier).reopen,
              child: Text(context.s.change),
            ),
          ],
        ),
        if (phase != null) Text(context.s.phaseLine(phase), style: t.bodySmall),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
            child: body,
          ),
        ),
      ],
    );
  }
}

/// The day's weather, large: the number she dresses for, what kind of
/// day that makes it, and whether it is wet or windy. Filled with the
/// day's colour, so it changes with her mood.
class _WeatherCard extends ConsumerWidget {
  const _WeatherCard({this.mood});

  final Mood? mood;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final on = scheme.onPrimary;
    final weather = ref.watch(weatherProvider);

    final Widget child = switch (weather) {
      AsyncData(:final value) => Row(
        children: [
          Text(
            '${value.feelsLike.round()}°',
            style: t.displayLarge!.copyWith(color: on, fontSize: 56),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.s.bandLabel(bandFor(value.feelsLike, mood: mood)),
                  style: t.headlineSmall!.copyWith(color: on),
                ),
                const SizedBox(height: 2),
                Text(
                  context.s.conditions(value),
                  style: t.bodyMedium!.copyWith(
                    color: on.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          Icon(
            value.rain
                ? Icons.umbrella_outlined
                : value.windy
                ? Icons.air
                : Icons.wb_sunny_outlined,
            color: on.withValues(alpha: 0.85),
            size: 28,
          ),
        ],
      ),
      AsyncError() => Text(
        context.s.weatherUnavailable,
        style: t.bodyMedium!.copyWith(color: on),
      ),
      _ => SizedBox(
        height: 56,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: on),
          ),
        ),
      ),
    };

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 18),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(AppMetrics.cardRadius),
      ),
      child: child,
    );
  }
}

/// The outfit the morning notification would have suggested, shown
/// before any question is answered: one tap and she is dressed. Hidden
/// until the week's forecast is in, when the closet can't make an
/// outfit, and once today's look is logged.
class _MorningPick extends ConsumerWidget {
  const _MorningPick({this.onTryOn});

  final void Function(Outfit)? onTryOn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    final MorningBrief? brief = ref.watch(todayBriefProvider);
    final outfit = brief?.outfit;
    final today = DateTime.now();
    final worn = ref.watch(styleProvider.select((s) => s.wornOn(today)));
    if (brief == null || outfit == null || worn != null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: Text(context.s.morningPick, style: t.headlineSmall),
                  ),
                  const SizedBox(width: 8),
                  Text(context.s.pickFor(brief.occasion), style: t.bodySmall),
                ],
              ),
              const SizedBox(height: 16),
              OutfitLayout(pieces: outfit.pieces, height: 200),
              if (brief.alerts.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  [
                    for (final a in brief.alerts)
                      context.s.alert(a, brief.change),
                  ].join(' '),
                  style: t.bodySmall!.copyWith(color: c.inkSoft),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonal(
                      style: FilledButton.styleFrom(
                        backgroundColor: c.tint,
                        foregroundColor: c.ink,
                      ),
                      onPressed: () => ref
                          .read(styleProvider.notifier)
                          .wore(
                            outfit,
                            null,
                            today,
                            occasion: brief.occasion.name,
                          ),
                      child: Text(context.s.wearingThis),
                    ),
                  ),
                  if (onTryOn != null) ...[
                    const SizedBox(width: 4),
                    IconButton(
                      onPressed: () => onTryOn!(outfit),
                      tooltip: context.s.seeOnMe,
                      icon: const Icon(Icons.camera_alt_outlined),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Today's logged look, when she took the morning pick without going
/// through the questions.
class _WornToday extends ConsumerWidget {
  const _WornToday();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final today = DateTime.now();
    final ids = ref.watch(styleProvider.select((s) => s.wornOn(today)));
    if (ids == null) return const SizedBox.shrink();
    final closet = ref.watch(closetProvider);
    final worn = [for (final id in ids) ...closet.where((i) => i.id == id)];
    if (worn.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
          child: Column(
            children: [
              OutfitLayout(pieces: worn, height: 220),
              const SizedBox(height: 16),
              Text(
                context.s.todaysLookNoted,
                style: t.titleLarge,
                textAlign: TextAlign.center,
              ),
              TextButton(
                onPressed: () => ref.read(styleProvider.notifier).unwear(today),
                child: Text(context.s.changedMind),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Question extends StatelessWidget {
  const _Question({required this.title, required this.child, this.hint});

  final String title;
  final String? hint;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              // Flexible, so a long question wraps on a narrow phone or
              // with large text instead of running off the edge.
              Flexible(child: Text(title, style: t.headlineSmall)),
              if (hint != null) ...[
                const SizedBox(width: 8),
                Text(hint!, style: t.bodySmall),
              ],
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _Chips extends StatelessWidget {
  const _Chips({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: 8, runSpacing: 8, children: children);
}

/// Three overlapping dots previewing a palette.
class _Swatches extends StatelessWidget {
  const _Swatches(this.colors);

  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 26,
      height: 14,
      child: Stack(
        children: [
          for (var i = 0; i < colors.length; i++)
            PositionedDirectional(
              start: i * 6.0,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: colors[i],
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
