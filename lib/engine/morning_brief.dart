import '../closet/closet_item.dart';
import '../state/check_in.dart';
import '../trips/forecast.dart';
import '../weather/weather.dart';
import 'outfit_engine.dart';
import 'style_profile.dart';

/// A heads-up worth a line in the morning message.
enum BriefAlert { umbrella, coat, muchColder, muchWarmer, noOuter }

/// What the morning notification says: the day's weather, where she is
/// probably going, one outfit, and anything to watch for.
class MorningBrief {
  const MorningBrief({
    required this.day,
    required this.occasion,
    required this.outfit,
    required this.alerts,
    this.change = 0,
  });

  final DayForecast day;
  final Occasion occasion;

  /// Null when the closet can't make an outfit yet.
  final Outfit? outfit;
  final List<BriefAlert> alerts;

  /// Degrees warmer (or colder, if negative) than the day before.
  final int change;
}

/// A change of this many degrees from one day to the next is worth
/// saying, because yesterday's clothes would be wrong today.
const bigChange = 5;

/// Where she is probably going on [day], before she has said.
///
/// What she has logged on this weekday before decides it, once there are
/// two or more of one kind. Until then her work days are work and the
/// rest is a casual day out.
Occasion guessOccasion(
  DateTime day,
  StyleProfile profile, {
  Set<int> workdays = const {1, 2, 3, 4, 5},
}) {
  Occasion? best;
  var most = 1.0;
  for (final o in Occasion.values) {
    final seen = profile.habit(day.weekday, o.name);
    if (seen > most) {
      best = o;
      most = seen;
    }
  }
  return best ??
      (workdays.contains(day.weekday) ? Occasion.work : Occasion.casual);
}

/// Composes the morning message for one day.
///
/// No questions are asked, so there is no mood: the outfit comes from
/// the weather, the guessed occasion and what she has taught the app.
/// [avoid] holds pieces to steer away from: what she wore in the last
/// couple of days, or what earlier mornings in the same batch already
/// suggested.
MorningBrief composeBrief({
  required List<ClosetItem> closet,
  required DayForecast day,
  DayForecast? yesterday,
  StyleProfile profile = const StyleProfile(),
  Set<String> avoid = const {},
  Set<int> workdays = const {1, 2, 3, 4, 5},
}) {
  final occasion = guessOccasion(day.date, profile, workdays: workdays);
  final request = OutfitRequest(
    mood: null,
    occasion: occasion,
    band: day.band,
    rain: day.rain,
  );
  final outfit = suggestOutfits(
    closet,
    request,
    count: 1,
    profile: profile,
    recentlyWorn: avoid,
  ).firstOrNull;

  final change = yesterday == null
      ? 0
      : (day.feelsLike - yesterday.feelsLike).round();
  final alerts = [
    if (day.rain) BriefAlert.umbrella,
    if (outfit != null && outfit.missingOuter)
      BriefAlert.noOuter
    else if (day.band == Band.freezing)
      BriefAlert.coat,
    if (change <= -bigChange) BriefAlert.muchColder,
    if (change >= bigChange) BriefAlert.muchWarmer,
  ];
  return MorningBrief(
    day: day,
    occasion: occasion,
    outfit: outfit,
    alerts: alerts,
    change: change,
  );
}

/// The next mornings' messages, one per forecast day, each steering away
/// from what the mornings before it suggested so a week of notifications
/// is not the same outfit seven times.
List<MorningBrief> composeWeek({
  required List<ClosetItem> closet,
  required List<DayForecast> days,
  StyleProfile profile = const StyleProfile(),
  Set<String> recentlyWorn = const {},
  Set<int> workdays = const {1, 2, 3, 4, 5},
}) {
  final out = <MorningBrief>[];
  var avoid = recentlyWorn;
  for (var i = 0; i < days.length; i++) {
    final brief = composeBrief(
      closet: closet,
      day: days[i],
      yesterday: i == 0 ? null : days[i - 1],
      profile: profile,
      avoid: avoid,
      workdays: workdays,
    );
    out.add(brief);
    // Two days back, like the daily engine.
    avoid = {
      for (final p in brief.outfit?.pieces ?? const <ClosetItem>[]) p.id,
      if (out.length > 1)
        for (final p
            in out[out.length - 2].outfit?.pieces ?? const <ClosetItem>[])
          p.id,
    };
  }
  return out;
}
