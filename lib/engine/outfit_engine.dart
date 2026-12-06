import 'package:flutter/painting.dart';

import '../closet/closet_item.dart';
import '../state/check_in.dart';
import '../theme/mood.dart';
import '../weather/weather.dart';
import 'style_profile.dart';

/// Everything the engine needs to know about today.
class OutfitRequest {
  const OutfitRequest({
    required this.mood,
    required this.occasion,
    required this.band,
    this.palette,
    this.rain = false,
    this.coverUp = false,
  });

  /// Null when nobody has been asked: a packing plan, or the morning
  /// notification that goes out before the check-in.
  final Mood? mood;

  /// True where covering shoulders and knees is the norm. Pieces tagged
  /// as open are avoided and covering ones preferred.
  final bool coverUp;
  final Occasion occasion;
  final PaletteChoice? palette;
  final Band band;
  final bool rain;

  /// Cold and freezing days, and rainy ones, call for an outer layer.
  bool get needsOuter => band == Band.freezing || band == Band.cold || rain;

  /// Mild days take a light outer layer if there is one.
  bool get likesOuter => needsOuter || band == Band.mild;
}

/// One suggested look, built only from pieces she owns.
class Outfit {
  const Outfit({
    this.top,
    this.bottom,
    this.dress,
    this.outerwear,
    this.shoes,
    this.bag,
    required this.score,
    required this.missingOuter,
  });

  final ClosetItem? top;
  final ClosetItem? bottom;
  final ClosetItem? dress;
  final ClosetItem? outerwear;
  final ClosetItem? shoes;
  final ClosetItem? bag;
  final double score;

  /// True when the weather calls for an outer layer and she owns none.
  final bool missingOuter;

  /// Pieces in the order they are laid out.
  List<ClosetItem> get pieces => [
    ?outerwear,
    ?dress,
    ?top,
    ?bottom,
    ?shoes,
    ?bag,
  ];
}

const _formalityTarget = {
  Occasion.work: 1.0,
  Occasion.date: 1.5,
  Occasion.party: 2.0,
  Occasion.restaurant: 1.0,
  Occasion.casual: 0.0,
  Occasion.home: 0.0,
};

const _warmthTarget = {
  Band.freezing: 2.0,
  Band.cold: 1.5,
  Band.mild: 1.0,
  Band.warm: 0.5,
  Band.hot: 0.0,
};

/// How warm the outer layer itself should be.
const _outerTarget = {
  Band.freezing: 2.0,
  Band.cold: 1.0,
  Band.mild: 0.0,
  Band.warm: 0.0,
  Band.hot: 0.0,
};

HSLColor _hsl(ClosetItem i) => HSLColor.fromColor(Color(i.color));

bool _isNeutral(HSLColor c) =>
    c.saturation < 0.15 || c.lightness < 0.15 || c.lightness > 0.9;

bool _warmHue(double h) => h <= 70 || h >= 330;

/// How well a piece's colour and character suit the mood, 0 to about 2.
double moodAffinity(ClosetItem item, Mood mood) {
  final c = _hsl(item);
  final h = c.hue, s = c.saturation, l = c.lightness;
  return switch (mood) {
    Mood.bold => s > 0.5 ? 1.5 : (l < 0.2 ? 0.5 : 0),
    Mood.soft => l > 0.65 && s < 0.6 ? 1.5 : 0,
    Mood.powerful => l < 0.3 ? 1.5 : 0,
    Mood.playful => s > 0.45 && l > 0.35 && l < 0.8 ? 1.5 : 0,
    Mood.calm => s < 0.25 ? 1.5 : 0,
    Mood.romantic =>
      (h >= 300 || h <= 20) && l > 0.35 && s > 0.15 ? 1.5 : (l > 0.7 ? 0.7 : 0),
    Mood.cozy => (_warmHue(h) && s < 0.6 ? 1.0 : 0.0) + item.warmth.index * 0.4,
    Mood.lowEffort =>
      (item.formality == Formality.casual ? 1.0 : 0.0) +
          (item.category == Category.dress ? 0.5 : 0.0),
  };
}

bool matchesPalette(ClosetItem item, PaletteChoice palette) {
  final c = _hsl(item);
  final h = c.hue, s = c.saturation, l = c.lightness;
  return switch (palette) {
    PaletteChoice.warmNeutrals =>
      (s < 0.45 && _warmHue(h)) || (s < 0.12 && l > 0.6),
    PaletteChoice.coolTones => h >= 150 && h <= 280 && s > 0.1,
    PaletteChoice.darks => l < 0.35,
    PaletteChoice.pastels => l > 0.7,
    PaletteChoice.brights => s > 0.55 && l > 0.3 && l < 0.75,
  };
}

/// How well two pieces' colours sit together. Neutrals go with anything;
/// close hues read as tonal; opposite hues as a deliberate contrast;
/// hues a third of the wheel apart tend to clash.
double pairHarmony(ClosetItem a, ClosetItem b) {
  final ca = _hsl(a), cb = _hsl(b);
  if (_isNeutral(ca) || _isNeutral(cb)) return 0.6;
  var d = (ca.hue - cb.hue).abs();
  if (d > 180) d = 360 - d;
  if (d < 35) return 0.8;
  if (d >= 150) return 0.5;
  if (d > 60 && d < 120) return -0.8;
  return 0;
}

double _itemScore(ClosetItem item, OutfitRequest r, {required double warmth}) {
  var s = 0.0;
  s -= 1.5 * (item.warmth.index - warmth).abs();
  s -= 1.2 * (item.formality.index - _formalityTarget[r.occasion]!).abs();
  if (r.mood != null) s += moodAffinity(item, r.mood!);
  if (r.coverUp) {
    s += switch (item.coverage) {
      Coverage.covered => 1.0,
      Coverage.open => -6.0,
      null => 0.0,
    };
  }
  // She asked for these colours outright, so this outweighs the mood's
  // colour leaning (at most 1.5 to 2).
  if (r.palette != null && matchesPalette(item, r.palette!)) s += 2.5;
  return s;
}

ClosetItem? _best(
  Iterable<ClosetItem> items,
  double Function(ClosetItem) score,
) {
  ClosetItem? best;
  var bestScore = double.negativeInfinity;
  for (final i in items) {
    final s = score(i);
    if (s > bestScore) {
      best = i;
      bestScore = s;
    }
  }
  return best;
}

/// Up to [count] outfits for today, best first, each using a different
/// main piece where the closet allows. Empty when there is neither a
/// dress nor a top-and-bottom pair to build on.
///
/// [profile] adds what has been learned about her taste, and pieces in
/// [recentlyWorn] are marked down so recent outfits aren't repeated.
///
/// [bias] adds a caller's own leaning to every piece. Packing uses it to
/// favour pieces already in the suitcase.
///
/// Deterministic: the same inputs always give the same outfits.
List<Outfit> suggestOutfits(
  List<ClosetItem> closet,
  OutfitRequest r, {
  int count = 3,
  StyleProfile profile = const StyleProfile(),
  Set<String> recentlyWorn = const {},
  double Function(ClosetItem)? bias,
}) {
  List<ClosetItem> of(Category c) => [
    for (final i in closet)
      if (i.category == c) i,
  ];
  final tops = of(Category.top), bottoms = of(Category.bottom);
  final dresses = of(Category.dress), outers = of(Category.outerwear);
  final shoes = of(Category.shoes), bags = of(Category.bag);
  final baseWarmth = _warmthTarget[r.band]!;

  // What she has taught the app, and a step away from the last few days.
  double taste(ClosetItem i) =>
      profile.itemBonus(i, r.mood) -
      (recentlyWorn.contains(i.id) ? 1.0 : 0.0) +
      (bias?.call(i) ?? 0.0);

  // Each piece is scored once, however many pairings it appears in.
  final scored = <String, double>{};
  double base(ClosetItem i) =>
      scored[i.id] ??= _itemScore(i, r, warmth: baseWarmth) + taste(i);

  // Looking up a learned pairing builds a key each time; skip it when
  // nothing has been learned about pairs.
  final knowsPairs =
      profile.weights.keys.any((k) => k.startsWith('pair:')) ||
      profile.seed.keys.any((k) => k.startsWith('pair:'));

  // Every possible foundation: a dress, or a top with a bottom.
  final bases =
      <
        ({ClosetItem? top, ClosetItem? bottom, ClosetItem? dress, double score})
      >[
        for (final d in dresses)
          // A dress stands in for two pieces, so its score counts twice.
          (top: null, bottom: null, dress: d, score: base(d) * 2 + 0.3),
        for (final t in tops)
          for (final b in bottoms)
            (
              top: t,
              bottom: b,
              dress: null,
              score:
                  base(t) +
                  base(b) +
                  pairHarmony(t, b) +
                  (knowsPairs ? profile.pairBonus(t, b) : 0),
            ),
      ];

  final picked = <Outfit>[];
  final used = <String, int>{};
  final remaining = [...bases];

  while (picked.length < count && remaining.isNotEmpty) {
    // Prefer foundations that don't repeat pieces already suggested.
    double adjusted(
      ({ClosetItem? top, ClosetItem? bottom, ClosetItem? dress, double score})
      b,
    ) =>
        b.score -
        1.5 *
            [
              b.top,
              b.bottom,
              b.dress,
            ].whereType<ClosetItem>().fold(0, (n, i) => n + (used[i.id] ?? 0));

    // The best foundation left. One pass, not a sort: a big closet has
    // tens of thousands of pairings and only the top one is needed.
    var bestAt = 0;
    var bestScore = adjusted(remaining[0]);
    for (var i = 1; i < remaining.length; i++) {
      final s = adjusted(remaining[i]);
      if (s > bestScore) {
        bestAt = i;
        bestScore = s;
      }
    }
    final b = remaining[bestAt];
    remaining[bestAt] = remaining.last;
    remaining.removeLast();
    final anchor = b.dress ?? b.top!;
    final lower = b.dress ?? b.bottom!;

    final outer = r.likesOuter
        ? _best(
            outers,
            (o) =>
                _itemScore(o, r, warmth: _outerTarget[r.band]!) +
                taste(o) +
                pairHarmony(o, anchor),
          )
        : null;

    picked.add(
      Outfit(
        top: b.top,
        bottom: b.bottom,
        dress: b.dress,
        outerwear: outer,
        shoes: _best(shoes, (s) => base(s) + pairHarmony(s, lower)),
        bag: _best(bags, (g) => base(g) + pairHarmony(g, anchor)),
        score: adjusted(b),
        missingOuter: r.needsOuter && outer == null,
      ),
    );
    for (final i in [b.top, b.bottom, b.dress].whereType<ClosetItem>()) {
      used[i.id] = (used[i.id] ?? 0) + 1;
    }
  }
  return picked;
}

const _moodOpeners = {
  Mood.cozy: 'Wrapped up and easy',
  Mood.bold: 'Turned all the way up',
  Mood.soft: 'Soft power',
  Mood.powerful: 'Fully in charge',
  Mood.playful: 'A little mischief',
  Mood.calm: 'Quiet and collected',
  Mood.romantic: 'A touch of romance',
  Mood.lowEffort: 'No effort, still put together',
};

const _occasionWords = {
  Occasion.work: 'a workday',
  Occasion.date: 'a date',
  Occasion.party: 'a party',
  Occasion.restaurant: 'dinner out',
  Occasion.casual: 'a day out',
  Occasion.home: 'a day at home',
};

/// The sentence shown under an outfit, assembled from fixed phrases.
String stylingLine(Outfit outfit, OutfitRequest r) {
  final opener =
      '${_moodOpeners[r.mood] ?? 'Put together'} for '
      '${_occasionWords[r.occasion]}.';
  final String layers;
  if (outfit.missingOuter) {
    layers = r.rain
        ? 'Rain is likely and there\'s no outer layer in your closet yet.'
        : 'It\'s cold out and there\'s no outer layer in your closet yet.';
  } else if (outfit.outerwear != null) {
    layers = switch (r.band) {
      Band.freezing => 'The outer layer does the heavy lifting.',
      Band.cold => 'Layered, so you can peel one off indoors.',
      _ =>
        r.rain
            ? 'A layer on top for the rain.'
            : 'A light layer in case it cools.',
    };
  } else {
    layers = switch (r.band) {
      Band.hot => 'Light and breathable for the heat.',
      Band.warm => 'One layer is all today needs.',
      _ => 'Kept simple.',
    };
  }
  return '$opener $layers';
}
