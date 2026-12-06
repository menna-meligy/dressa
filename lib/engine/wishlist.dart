import '../closet/closet_item.dart';
import 'style_profile.dart';

/// What kind of purchase a [Gap] is. Lets other languages word it.
enum GapKind {
  top,
  bottom,
  anotherTop,
  anotherBottom,
  neutral,
  outer,
  warmCoat,
  lightJacket,
  dressy,
  shoes,
  bag,
}

/// One thing worth buying, and why.
class Gap {
  const Gap({
    required this.kind,
    required this.title,
    required this.reason,
    this.unlocks = 0,
    this.tops = 0,
    this.bottoms = 0,
  });

  final GapKind kind;

  /// How many tops and bottoms she owns, for wording the reason.
  final int tops;
  final int bottoms;

  final String title;
  final String reason;

  /// How many new top-and-bottom or dress foundations this would add.
  /// Zero for pieces that complete outfits without adding new ones.
  final int unlocks;
}

String _plural(int n, String one, String many) =>
    n == 1 ? '1 $one' : '$n $many';

/// The few purchases that would do the most for this closet, most useful
/// first. Empty when the closet is empty or nothing stands out.
///
/// Works from counts, not taste: a new bottom is worth one outfit per
/// top she owns, so the scarcer side of the closet is the better buy.
List<Gap> findGaps(List<ClosetItem> closet) {
  if (closet.isEmpty) return const [];

  List<ClosetItem> of(Category c) => [
    for (final i in closet)
      if (i.category == c) i,
  ];
  final tops = of(Category.top), bottoms = of(Category.bottom);
  final dresses = of(Category.dress), outers = of(Category.outerwear);
  final shoes = of(Category.shoes), bags = of(Category.bag);
  final main = [...tops, ...bottoms, ...dresses];

  // Foundations first: without these there is no outfit at all.
  final essentials = <Gap>[];
  if (dresses.isEmpty && (tops.isEmpty || bottoms.isEmpty)) {
    if (tops.isEmpty) {
      essentials.add(
        Gap(
          kind: GapKind.top,
          bottoms: bottoms.length,
          title: 'A top',
          reason: bottoms.isEmpty
              ? 'An outfit starts with a top and a bottom, or a dress.'
              : 'Pairs with the ${_plural(bottoms.length, 'bottom', 'bottoms')} '
                    'you own.',
          unlocks: bottoms.length,
        ),
      );
    }
    if (bottoms.isEmpty) {
      essentials.add(
        Gap(
          kind: GapKind.bottom,
          tops: tops.length,
          title: 'A bottom',
          reason: tops.isEmpty
              ? 'An outfit starts with a top and a bottom, or a dress.'
              : 'Pairs with the ${_plural(tops.length, 'top', 'tops')} you own.',
          unlocks: tops.length,
        ),
      );
    }
  }

  final gaps = <Gap>[];

  // The scarcer side of a lopsided closet.
  if (tops.isNotEmpty && bottoms.isNotEmpty && tops.length != bottoms.length) {
    final moreTops = tops.length > bottoms.length;
    final n = moreTops ? tops.length : bottoms.length;
    if (n >= 2) {
      gaps.add(
        Gap(
          kind: moreTops ? GapKind.anotherBottom : GapKind.anotherTop,
          tops: tops.length,
          bottoms: bottoms.length,
          title: moreTops ? 'Another bottom' : 'Another top',
          reason: moreTops
              ? 'You have ${tops.length} tops and only '
                    '${_plural(bottoms.length, 'bottom', 'bottoms')}. One more '
                    'bottom pairs with every top.'
              : 'You have ${bottoms.length} bottoms and only '
                    '${_plural(tops.length, 'top', 'tops')}. One more top '
                    'pairs with every bottom.',
          unlocks: n,
        ),
      );
    }
  }

  // A neutral, when nearly everything is a colour.
  bool neutral(ClosetItem i) =>
      const {'neutral', 'dark', 'light'}.contains(colourBucket(i.color));
  final coloured = main.where((i) => !neutral(i)).length;
  if (main.length >= 4 && coloured / main.length > 0.75) {
    gaps.add(
      Gap(
        kind: GapKind.neutral,
        title: 'A neutral top or bottom',
        reason:
            'Almost everything you own is a colour. Black, white, grey or '
            'beige goes with all $coloured of those pieces.',
        unlocks: tops.length > bottoms.length ? tops.length : bottoms.length,
      ),
    );
  }

  // Completers: they finish outfits rather than add new ones.
  if (main.isNotEmpty) {
    if (outers.isEmpty) {
      gaps.add(
        const Gap(
          kind: GapKind.outer,
          title: 'An outer layer',
          reason: 'There\'s nothing to put on top when it\'s cold or raining.',
        ),
      );
    } else if (!outers.any((o) => o.warmth == Warmth.warm)) {
      gaps.add(
        const Gap(
          kind: GapKind.warmCoat,
          title: 'A warm coat',
          reason:
              'Your outer layers are all light, so cold days are uncovered.',
        ),
      );
    } else if (!outers.any((o) => o.warmth != Warmth.warm)) {
      gaps.add(
        const Gap(
          kind: GapKind.lightJacket,
          title: 'A light jacket',
          reason:
              'Your outer layers are all warm, so mild days have nothing '
              'to layer.',
        ),
      );
    }

    if (!main.any((i) => i.formality == Formality.dressy)) {
      gaps.add(
        const Gap(
          kind: GapKind.dressy,
          title: 'Something dressy',
          reason:
              'Nothing in your closet is dressy enough for a party or a date.',
        ),
      );
    }
    if (shoes.isEmpty) {
      gaps.add(
        const Gap(
          kind: GapKind.shoes,
          title: 'A pair of shoes',
          reason: 'No shoes in your closet yet, so outfits stop at the ankle.',
        ),
      );
    }
    if (bags.isEmpty) {
      gaps.add(
        const Gap(
          kind: GapKind.bag,
          title: 'A bag',
          reason: 'No bag in your closet yet to finish a look.',
        ),
      );
    }
  }

  // Stable sort: biggest unlock first, original order between equals.
  final ranked = [for (var i = 0; i < gaps.length; i++) (i, gaps[i])]
    ..sort((a, b) {
      final byUnlock = b.$2.unlocks.compareTo(a.$2.unlocks);
      return byUnlock != 0 ? byUnlock : a.$1.compareTo(b.$1);
    });
  return [...essentials, for (final g in ranked) g.$2].take(5).toList();
}
