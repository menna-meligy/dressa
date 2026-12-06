import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/mood.dart';

/// Where she is going today.
enum Occasion {
  work('Work'),
  date('Date'),
  party('Party'),
  restaurant('Restaurant'),
  casual('Casual day out'),
  home('Staying home');

  const Occasion(this.label);
  final String label;
}

/// The optional colour direction for the day.
enum PaletteChoice {
  warmNeutrals('Warm neutrals', [
    Color(0xFFEDE3D2),
    Color(0xFFC19A6B),
    Color(0xFF7D5236),
  ]),
  coolTones('Cool tones', [
    Color(0xFFDDE5EC),
    Color(0xFF8FA3B5),
    Color(0xFF3F556B),
  ]),
  darks('Darks', [Color(0xFF55606B), Color(0xFF3B1F3F), Color(0xFF2A1A24)]),
  pastels('Pastels', [Color(0xFFE9BFC0), Color(0xFFCFE0D2), Color(0xFFD9D2EC)]),
  brights('Brights', [Color(0xFFA3242F), Color(0xFFD9A21B), Color(0xFF1F7A6B)]);

  const PaletteChoice(this.label, this.swatches);
  final String label;
  final List<Color> swatches;
}

/// The answers to the three morning questions.
@immutable
class CheckIn {
  const CheckIn({
    this.mood,
    this.occasion,
    this.palette,
    this.done = false,
    this.day,
  });

  final Mood? mood;
  final Occasion? occasion;
  final PaletteChoice? palette;

  /// True once she has tapped "Get me dressed".
  final bool done;

  /// The day these answers were given for, set when [done] becomes true.
  final DateTime? day;

  bool get canFinish => mood != null && occasion != null;
}

class CheckInNotifier extends Notifier<CheckIn> {
  @override
  CheckIn build() => const CheckIn();

  void setMood(Mood? mood) => state = CheckIn(
    mood: mood,
    occasion: state.occasion,
    palette: state.palette,
  );

  void setOccasion(Occasion? occasion) => state = CheckIn(
    mood: state.mood,
    occasion: occasion,
    palette: state.palette,
  );

  void setPalette(PaletteChoice? palette) => state = CheckIn(
    mood: state.mood,
    occasion: state.occasion,
    palette: palette,
  );

  void finish([DateTime? now]) {
    if (!state.canFinish) return;
    final t = now ?? DateTime.now();
    state = CheckIn(
      mood: state.mood,
      occasion: state.occasion,
      palette: state.palette,
      done: true,
      day: DateTime(t.year, t.month, t.day),
    );
  }

  /// Clears answers given on an earlier day, so each morning starts
  /// with the three questions again. Returns true if it cleared them.
  bool expireIfStale(DateTime now) {
    final day = state.day;
    if (day == null) return false;
    if (day.year == now.year && day.month == now.month && day.day == now.day) {
      return false;
    }
    state = const CheckIn();
    return true;
  }

  /// Reopens the questions, keeping the previous answers selected.
  void reopen() => state = CheckIn(
    mood: state.mood,
    occasion: state.occasion,
    palette: state.palette,
  );
}

final checkInProvider = NotifierProvider<CheckInNotifier, CheckIn>(
  CheckInNotifier.new,
);
