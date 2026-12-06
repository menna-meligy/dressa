import 'package:flutter/painting.dart';

import '../closet/closet_item.dart';
import 'outfit_engine.dart';
import 'wishlist.dart';

/// The short answer when she holds a piece up in a shop.
enum Verdict {
  /// It fills a gap or opens up several outfits.
  buy,

  /// It works with some of what she owns; nothing more.
  maybe,

  /// She owns its twin, or it goes with nothing she has.
  skip,
}

/// What was found about a piece she is thinking of buying.
class ShopCheck {
  const ShopCheck({
    required this.verdict,
    required this.goesWith,
    required this.similar,
    required this.fills,
    required this.countsAsOutfits,
  });

  final Verdict verdict;

  /// Pieces she owns that it can be worn with, best match first.
  final List<ClosetItem> goesWith;

  /// Pieces she owns that are close to the same thing.
  final List<ClosetItem> similar;

  /// The wishlist gap it would close, if any.
  final GapKind? fills;

  /// True for tops and bottoms, where each match is a whole new outfit.
  /// For shoes, bags, dresses and outer layers the matches are looks it
  /// finishes rather than adds.
  final bool countsAsOutfits;

  /// New outfits it makes, or looks it completes.
  int get count => goesWith.length;
}

HSLColor _hsl(ClosetItem i) => HSLColor.fromColor(Color(i.color));

bool _neutral(ClosetItem i) {
  final c = _hsl(i);
  return c.saturation < 0.15 || c.lightness < 0.15 || c.lightness > 0.9;
}

/// Close enough to be "the same thing again": same kind of piece, same
/// weight, and a colour she would describe with the same word.
bool isSimilar(ClosetItem a, ClosetItem b) {
  if (a.category != b.category || a.warmth != b.warmth) return false;
  final ca = _hsl(a), cb = _hsl(b);
  if ((ca.lightness - cb.lightness).abs() > 0.2) return false;
  if (_neutral(a) || _neutral(b)) return _neutral(a) && _neutral(b);
  var d = (ca.hue - cb.hue).abs();
  if (d > 180) d = 360 - d;
  return d < 25 && (ca.saturation - cb.saturation).abs() < 0.35;
}

/// Whether two pieces can share an outfit: colours that sit together and
/// a dressiness no more than one step apart.
bool _wearable(ClosetItem a, ClosetItem b) =>
    pairHarmony(a, b) >= 0 &&
    (a.formality.index - b.formality.index).abs() <= 1;

bool _fills(GapKind gap, ClosetItem c) => switch (gap) {
  GapKind.top || GapKind.anotherTop => c.category == Category.top,
  GapKind.bottom || GapKind.anotherBottom => c.category == Category.bottom,
  GapKind.neutral =>
    (c.category == Category.top || c.category == Category.bottom) &&
        _neutral(c),
  GapKind.outer => c.category == Category.outerwear,
  GapKind.warmCoat =>
    c.category == Category.outerwear && c.warmth == Warmth.warm,
  GapKind.lightJacket =>
    c.category == Category.outerwear && c.warmth != Warmth.warm,
  GapKind.dressy =>
    c.formality == Formality.dressy &&
        (c.category == Category.top ||
            c.category == Category.bottom ||
            c.category == Category.dress),
  GapKind.shoes => c.category == Category.shoes,
  GapKind.bag => c.category == Category.bag,
};

/// Should she buy [candidate], given what is already in [closet]?
///
/// Four questions, in the order a careful shopper asks them:
///  1. Do I already own this? Two near-twins means skip.
///  2. Does it go with anything I own? If I own things it could be worn
///     with and it suits none of them, skip.
///  3. Does it close a real gap in my closet? Then buy.
///  4. Otherwise three or more matches is a buy, and fewer is a maybe.
ShopCheck checkPiece(ClosetItem candidate, List<ClosetItem> closet) {
  final similar = [
    for (final i in closet)
      if (isSimilar(candidate, i)) i,
  ];

  // What it would be worn with.
  final Iterable<ClosetItem> partners = switch (candidate.category) {
    Category.top => closet.where((i) => i.category == Category.bottom),
    Category.bottom => closet.where((i) => i.category == Category.top),
    // A dress is an outfit by itself; what matters is what finishes it.
    Category.dress => closet.where(
      (i) =>
          i.category == Category.outerwear ||
          i.category == Category.shoes ||
          i.category == Category.bag,
    ),
    Category.outerwear => closet.where(
      (i) => i.category == Category.top || i.category == Category.dress,
    ),
    Category.shoes || Category.bag || Category.accessory => closet.where(
      (i) =>
          i.category == Category.top ||
          i.category == Category.bottom ||
          i.category == Category.dress,
    ),
  };
  final goesWith = [
    for (final p in partners)
      if (_wearable(candidate, p)) p,
  ]..sort(
    (a, b) => pairHarmony(candidate, b).compareTo(pairHarmony(candidate, a)),
  );

  final fills = findGaps(closet)
      .map((g) => g.kind)
      .where((k) => _fills(k, candidate))
      .firstOrNull;

  // She owns things it could be worn with, and it suits none of them.
  final orphan =
      candidate.category != Category.dress &&
      partners.isNotEmpty &&
      goesWith.isEmpty;

  final Verdict verdict;
  if (similar.length >= 2 || orphan) {
    verdict = Verdict.skip;
  } else if (fills != null && similar.isEmpty) {
    verdict = Verdict.buy;
  } else if (goesWith.length >= 3 && similar.isEmpty) {
    verdict = Verdict.buy;
  } else {
    verdict = Verdict.maybe;
  }

  return ShopCheck(
    verdict: verdict,
    goesWith: goesWith,
    similar: similar,
    fills: fills,
    countsAsOutfits:
        candidate.category == Category.top ||
        candidate.category == Category.bottom,
  );
}
