import 'package:flutter/foundation.dart';

/// The four phases, with the styling direction each one leans toward.
/// These are style suggestions only, never health advice.
enum CyclePhase {
  menstrual('Period', 'leaning comfortable and darker'),
  follicular('Follicular', 'leaning lighter and brighter'),
  ovulatory('Ovulatory', 'leaning bold and dressed-up'),
  luteal('Luteal', 'leaning soft and easy');

  const CyclePhase(this.label, this.leaning);
  final String label;
  final String leaning;
}

@immutable
class CycleSettings {
  const CycleSettings({
    this.enabled = false,
    this.lastPeriodStart,
    this.cycleLength = 28,
    this.periodLength = 5,
  });

  /// Off until she turns it on.
  final bool enabled;
  final DateTime? lastPeriodStart;
  final int cycleLength;
  final int periodLength;

  static const minCycle = 21;
  static const maxCycle = 40;

  CycleSettings copyWith({
    bool? enabled,
    DateTime? lastPeriodStart,
    int? cycleLength,
  }) => CycleSettings(
    enabled: enabled ?? this.enabled,
    lastPeriodStart: lastPeriodStart ?? this.lastPeriodStart,
    cycleLength: (cycleLength ?? this.cycleLength).clamp(minCycle, maxCycle),
    periodLength: periodLength,
  );

  Map<String, Object?> toJson() => {
    'enabled': enabled,
    'lastPeriodStart': lastPeriodStart?.toIso8601String(),
    'cycleLength': cycleLength,
    'periodLength': periodLength,
  };

  factory CycleSettings.fromJson(Map<String, Object?> json) => CycleSettings(
    enabled: json['enabled'] as bool? ?? false,
    lastPeriodStart: json['lastPeriodStart'] == null
        ? null
        : DateTime.parse(json['lastPeriodStart']! as String),
    cycleLength: json['cycleLength'] as int? ?? 28,
    periodLength: json['periodLength'] as int? ?? 5,
  );

  /// Day of the cycle on [today], counting the first day of the period
  /// as day 1. Null when the feature is off, no date is set, or the
  /// date is in the future. Repeats every [cycleLength] days, so it
  /// keeps estimating if she doesn't update the date.
  int? dayOn(DateTime today) {
    final start = lastPeriodStart;
    if (!enabled || start == null) return null;
    final days = DateTime(
      today.year,
      today.month,
      today.day,
    ).difference(DateTime(start.year, start.month, start.day)).inDays;
    if (days < 0) return null;
    return days % cycleLength + 1;
  }

  /// The estimated phase on [today], or null when [dayOn] is null.
  ///
  /// Ovulation is estimated at 14 days before the next period, the usual
  /// textbook figure; the ovulatory phase is that day and one either
  /// side. This is a calendar estimate, not a measurement.
  CyclePhase? phaseOn(DateTime today) {
    final day = dayOn(today);
    if (day == null) return null;
    final ovulation = cycleLength - 14;
    if (day <= periodLength) return CyclePhase.menstrual;
    if (day < ovulation - 1) return CyclePhase.follicular;
    if (day <= ovulation + 1) return CyclePhase.ovulatory;
    return CyclePhase.luteal;
  }
}

const _hues = ['h0', 'h1', 'h2', 'h3', 'h4', 'h5'];

/// The small weights a phase adds to the engine's scores. They use the
/// same keys as the style seed. Every value is at most 0.5, below what a
/// mood (1.5), a palette (2.5) or a warmth mismatch (1.5 a step) is
/// worth, so the phase tilts a close call and never overrides what she
/// asked for today.
Map<String, double> cycleLeaning(CyclePhase? phase) => switch (phase) {
  null => const {},
  CyclePhase.menstrual => const {'colour:dark': 0.5, 'formality:casual': 0.4},
  CyclePhase.follicular => {
    'colour:light': 0.4,
    for (final h in _hues) 'colour:$h': 0.3,
  },
  CyclePhase.ovulatory => {
    for (final h in _hues) 'colour:$h': 0.4,
    'formality:dressy': 0.3,
  },
  CyclePhase.luteal => const {'colour:neutral': 0.3, 'formality:casual': 0.3},
};

/// Adds weight maps together key by key.
Map<String, double> mergeWeights(Iterable<Map<String, double>> maps) {
  final out = <String, double>{};
  for (final m in maps) {
    m.forEach((k, v) => out[k] = (out[k] ?? 0) + v);
  }
  return out;
}
