import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../closet/closet_state.dart';
import '../engine/morning_brief.dart';
import '../l10n/strings.dart';
import '../state/inspiration_state.dart';
import '../state/style_state.dart';
import '../trips/forecast.dart';
import '../weather/weather.dart';
import 'morning_scheduler.dart';
import 'notify_settings.dart';

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Turns a week of forecast into the notifications to schedule.
///
/// One per day from today on, at the chosen time, skipping any whose
/// time has already passed and today's if she has already logged what
/// she is wearing. Days the closet can't dress are skipped too: a
/// notification with no outfit in it is noise.
List<MorningMessage> planMornings({
  required List<MorningBrief> briefs,
  required NotifySettings settings,
  required DateTime now,
  required S strings,
  bool wornToday = false,
}) => [
  for (final b in briefs)
    if (b.outfit != null && !(wornToday && _sameDay(b.day.date, now)))
      if (DateTime(
            b.day.date.year,
            b.day.date.month,
            b.day.date.day,
            settings.hour,
            settings.minute,
          )
          case final at when at.isAfter(now))
        MorningMessage(
          when: at,
          title: strings.briefTitle(b),
          body: strings.briefBody(b),
        ),
];

/// The mornings from today on, composed from the week's forecast, or
/// null while the forecast is loading or unreachable.
final weekBriefsProvider = Provider<List<MorningBrief>?>((ref) {
  final week = ref.watch(weekProvider).value;
  if (week == null || week.isEmpty) return null;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final from = week.indexWhere((d) => !d.date.isBefore(today));
  if (from < 0) return null;
  final style = ref.watch(styleProvider);
  final seed = ref.watch(inspirationProvider.select((i) => i.seed));
  final settings = ref.watch(notifySettingsProvider);
  final briefs = composeWeek(
    closet: ref.watch(closetProvider),
    days: week.sublist(from),
    profile: style.profile.withSeed(seed),
    recentlyWorn: style.recentlyWorn(now),
    workdays: settings.workdays,
  );
  // "Colder than yesterday" for the first morning needs the day before
  // today, which the batch above did not see.
  if (from > 0 && briefs.isNotEmpty) {
    final DayForecast yesterday = week[from - 1];
    briefs[0] = composeBrief(
      closet: ref.watch(closetProvider),
      day: week[from],
      yesterday: yesterday,
      profile: style.profile.withSeed(seed),
      avoid: style.recentlyWorn(now),
      workdays: settings.workdays,
    );
  }
  return briefs;
});

/// Today's morning pick, shown on the Today tab before the check-in.
final todayBriefProvider = Provider<MorningBrief?>(
  (ref) => ref.watch(weekBriefsProvider)?.firstOrNull,
);

/// Re-schedules the coming mornings' notifications from the newest
/// forecast and closet. Called whenever either may have changed: when
/// the app opens or comes back, and after settings change.
Future<void> syncMornings(Ref ref, S strings) async {
  final scheduler = ref.read(morningSchedulerProvider);
  if (!scheduler.supported) return;
  try {
    final settings = ref.read(notifySettingsProvider);
    if (!settings.enabled) {
      await scheduler.cancelAll();
      return;
    }
    await ref.read(weekProvider.future);
    final briefs = ref.read(weekBriefsProvider);
    if (briefs == null) return; // keep what was scheduled before
    final now = DateTime.now();
    await scheduler.schedule(
      planMornings(
        briefs: briefs,
        settings: settings,
        now: now,
        strings: strings,
        wornToday: ref.read(styleProvider).wornOn(now) != null,
      ),
    );
  } catch (e) {
    debugPrint('Morning notifications not scheduled: $e');
  }
}

/// Lets widgets trigger [syncMornings].
final morningSyncProvider = Provider<Future<void> Function(S)>(
  (ref) => (strings) => syncMornings(ref, strings),
);
