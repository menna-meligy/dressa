import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../closet/closet_item.dart';
import '../theme/mood.dart';

/// Coarse colour family, so what is learned about one burgundy piece
/// carries over to the next burgundy piece she adds.
String colourBucket(int color) {
  final c = HSLColor.fromColor(Color(color));
  if (c.lightness < 0.2) return 'dark';
  if (c.lightness > 0.85) return 'light';
  if (c.saturation < 0.15) return 'neutral';
  return 'h${c.hue ~/ 60 % 6}';
}

String _pairKey(ClosetItem a, ClosetItem b) {
  final ids = [a.id, b.id]..sort();
  return 'pair:${ids[0]}|${ids[1]}';
}

/// What the app has learned about her taste: a set of named weights that
/// are added to the engine's scores. Positive means "more of this".
///
/// Four kinds of weight, from most specific to most general:
///  * `item:ID`                  she likes wearing this piece
///  * `mood:M|item:ID`           this piece, in this mood
///  * `pair:ID|ID`               this top with this bottom
///  * `mood:M|colour:BUCKET`     this colour family, in this mood
///
/// The seed adds three broader kinds: `colour:BUCKET`, `category:C` and
/// `formality:F`.
@immutable
class StyleProfile {
  const StyleProfile([this.weights = const {}, this.seed = const {}]);

  /// Learned from what she wears and skips.
  final Map<String, double> weights;

  /// Starting taste from her inspiration photos and style tags. Kept
  /// apart from [weights] so changing a photo replaces it cleanly.
  final Map<String, double> seed;

  StyleProfile withSeed(Map<String, double> seed) =>
      StyleProfile(weights, seed);

  /// Weights never grow past this, so one habit can't drown out the
  /// weather and occasion rules.
  static const limit = 3.0;

  /// Feedback strengths.
  static const wore = 1.0;
  static const skipped = -0.3;

  double _w(String key) => (weights[key] ?? 0) + (seed[key] ?? 0);

  /// [mood] is null when she hasn't been asked; then only what holds in
  /// every mood counts.
  double itemBonus(ClosetItem item, Mood? mood) =>
      _w('item:${item.id}') +
      (mood == null
          ? 0
          : _w('mood:${mood.name}|item:${item.id}') +
                _w('mood:${mood.name}|colour:${colourBucket(item.color)}')) +
      _w('colour:${colourBucket(item.color)}') +
      _w('category:${item.category.name}') +
      _w('formality:${item.formality.name}');

  double pairBonus(ClosetItem a, ClosetItem b) => _w(_pairKey(a, b));

  /// How many times she has dressed for [occasion] on this weekday
  /// (1 is Monday). Lets the morning notification guess where she is
  /// going before she says.
  double habit(int weekday, String occasion) =>
      weights['habit:$weekday|$occasion'] ?? 0;

  /// A new profile that remembers one more [occasion] on [weekday].
  StyleProfile withHabit(int weekday, String occasion) => StyleProfile({
    ...weights,
    'habit:$weekday|$occasion': habit(weekday, occasion) + 1,
  }, seed);

  /// A new profile after one piece of feedback on an outfit. [strength]
  /// is [wore] or [skipped]: wearing a look teaches more than passing
  /// over it, because a skip may only mean "not today".
  StyleProfile learned({
    required List<ClosetItem> pieces,
    required Mood mood,
    required double strength,
    ClosetItem? top,
    ClosetItem? bottom,
  }) {
    final next = {...weights};
    void bump(String key, double amount) {
      next[key] = ((next[key] ?? 0) + amount * strength).clamp(-limit, limit);
    }

    final families = <String>{};
    for (final p in pieces) {
      bump('item:${p.id}', 0.4);
      bump('mood:${mood.name}|item:${p.id}', 0.6);
      families.add(colourBucket(p.color));
    }
    // Once per family, so an all-black outfit doesn't count four times.
    for (final f in families) {
      bump('mood:${mood.name}|colour:$f', 0.3);
    }
    if (top != null && bottom != null) bump(_pairKey(top, bottom), 0.5);
    return StyleProfile(next, seed);
  }
}

/// The style words she can pick to describe her taste.
enum StyleTag {
  minimal('Minimal'),
  feminine('Feminine'),
  street('Street'),
  classic('Classic');

  const StyleTag(this.label);
  final String label;
}

const _tagSeeds = <StyleTag, Map<String, double>>{
  StyleTag.minimal: {
    'colour:neutral': 0.4,
    'colour:dark': 0.4,
    'colour:light': 0.4,
  },
  StyleTag.feminine: {
    'category:dress': 0.4,
    'colour:h5': 0.3,
    'colour:h0': 0.2,
  },
  StyleTag.street: {'formality:casual': 0.4},
  StyleTag.classic: {'formality:smart': 0.4, 'colour:neutral': 0.2},
};

/// Starting weights from inspiration photos and style tags, so the very
/// first suggestions already lean her way.
///
/// [palettes] holds each photo's main colours. A colour family gains 0.4
/// for every photo it appears in, up to 1.2: a family seen in all three
/// photos matters more than one seen once.
Map<String, double> seedWeights(
  Iterable<List<int>> palettes,
  Set<StyleTag> tags,
) {
  final seed = <String, double>{};
  void add(String key, double amount, {double max = 1.2}) {
    final v = (seed[key] ?? 0) + amount;
    seed[key] = v > max ? max : v;
  }

  for (final palette in palettes) {
    for (final family in {for (final c in palette) colourBucket(c)}) {
      add('colour:$family', 0.4);
    }
  }
  for (final tag in tags) {
    _tagSeeds[tag]!.forEach(add);
  }
  return seed;
}
