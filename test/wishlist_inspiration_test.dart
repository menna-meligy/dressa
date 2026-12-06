import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dressa/closet/closet_item.dart';
import 'package:dressa/closet/photo_processing.dart';
import 'package:dressa/engine/outfit_engine.dart';
import 'package:dressa/engine/style_profile.dart';
import 'package:dressa/engine/wishlist.dart';
import 'package:dressa/state/check_in.dart';
import 'package:dressa/state/inspiration_state.dart';
import 'package:dressa/theme/mood.dart';
import 'package:dressa/weather/weather.dart';

var _n = 0;
ClosetItem item(
  Category c, {
  int color = 0xFF808080,
  Warmth warmth = Warmth.medium,
  Formality formality = Formality.casual,
  String? id,
}) => ClosetItem(
  id: id ?? 'i${_n++}',
  category: c,
  warmth: warmth,
  formality: formality,
  color: color,
  createdAt: DateTime(2026),
);

List<String> titles(List<ClosetItem> closet) => [
  for (final g in findGaps(closet)) g.title,
];

void main() {
  group('wishlist', () {
    test('an empty closet has no list', () {
      expect(findGaps([]), isEmpty);
    });

    test(
      'tops with no bottoms: a bottom comes first, worth one outfit per top',
      () {
        final gaps = findGaps([for (var i = 0; i < 3; i++) item(Category.top)]);
        expect(gaps.first.title, 'A bottom');
        expect(gaps.first.unlocks, 3);
      },
    );

    test('a lopsided closet is told to buy the scarcer side', () {
      final gaps = findGaps([
        for (var i = 0; i < 5; i++) item(Category.top),
        item(Category.bottom),
      ]);
      expect(gaps.first.title, 'Another bottom');
      expect(gaps.first.unlocks, 5);
    });

    test('missing outer layer, shoes, bag and dressy pieces are listed', () {
      final t = titles([item(Category.top), item(Category.bottom)]);
      expect(
        t,
        containsAll([
          'An outer layer',
          'Something dressy',
          'A pair of shoes',
          'A bag',
        ]),
      );
    });

    test('only light outer layers asks for a warm coat, and the reverse', () {
      final base = [item(Category.top), item(Category.bottom)];
      expect(
        titles([...base, item(Category.outerwear, warmth: Warmth.light)]),
        contains('A warm coat'),
      );
      expect(
        titles([...base, item(Category.outerwear, warmth: Warmth.warm)]),
        contains('A light jacket'),
      );
    });

    test('a closet of colours is told to add a neutral', () {
      final closet = [
        item(Category.top, color: 0xFFD0202A),
        item(Category.top, color: 0xFF2040C0),
        item(Category.bottom, color: 0xFF20A040),
        item(Category.bottom, color: 0xFFD0A020),
      ];
      expect(titles(closet), contains('A neutral top or bottom'));
      expect(
        titles([
          ...closet.take(2),
          item(Category.bottom),
          item(Category.bottom),
        ]),
        isNot(contains('A neutral top or bottom')),
      );
    });

    test('a complete, balanced closet has nothing to buy', () {
      expect(
        findGaps([
          item(Category.top),
          item(Category.bottom),
          item(Category.dress, formality: Formality.dressy),
          item(Category.outerwear, warmth: Warmth.light),
          item(Category.outerwear, warmth: Warmth.warm),
          item(Category.shoes),
          item(Category.bag),
        ]),
        isEmpty,
      );
    });

    test('never more than five suggestions', () {
      expect(
        findGaps([
          for (var i = 0; i < 4; i++) item(Category.top, color: 0xFFD0202A),
          item(Category.bottom, color: 0xFF2040C0),
        ]).length,
        lessThanOrEqualTo(5),
      );
    });
  });

  group('inspiration', () {
    test('top colours are returned most common first', () {
      // 8x8, centre 4x4 counted: 10 red pixels, 6 blue.
      final rgba = Uint8List(8 * 8 * 4);
      var seen = 0;
      for (var y = 2; y < 6; y++) {
        for (var x = 2; x < 6; x++) {
          rgba.setAll(
            (y * 8 + x) * 4,
            seen++ < 10 ? [208, 32, 42, 255] : [32, 64, 192, 255],
          );
        }
      }
      expect(topColors(rgba, 8, 8), [0xFFD0202A, 0xFF2040C0]);
    });

    test('a colour seen in more photos gets a bigger seed, up to a cap', () {
      const red = 0xFFD0202A, blue = 0xFF2040C0;
      final seed = seedWeights([
        [red, blue],
        [red],
        [red],
        [red],
      ], {});
      expect(seed['colour:h5'], closeTo(1.2, 1e-9), reason: 'capped');
      expect(seed['colour:h3'], closeTo(0.4, 1e-9));
    });

    test('style tags add their leanings', () {
      final seed = seedWeights([], {StyleTag.classic, StyleTag.minimal});
      expect(seed['formality:smart'], 0.4);
      expect(seed['colour:neutral'], closeTo(0.6, 1e-9));
    });

    test('inspiration colours change the first suggestion', () {
      final closet = [
        item(Category.top, id: 'grey'),
        item(Category.top, id: 'red', color: 0xFFD0202A),
        item(Category.bottom, id: 'b'),
      ];
      const r = OutfitRequest(
        mood: Mood.lowEffort,
        occasion: Occasion.casual,
        band: Band.mild,
      );
      expect(suggestOutfits(closet, r).first.top!.id, 'grey');
      final seeded = const StyleProfile().withSeed(
        seedWeights([
          [0xFFD0202A],
        ], {}),
      );
      expect(suggestOutfits(closet, r, profile: seeded).first.top!.id, 'red');
    });

    test('at most three photos, and tags toggle and persist', () async {
      final store = MemoryInspirationStore();
      ProviderContainer open() => ProviderContainer(
        overrides: [inspirationStoreProvider.overrideWithValue(store)],
      );
      final first = open();
      final n = first.read(inspirationProvider.notifier);
      for (var i = 0; i < 5; i++) {
        await n.add(
          Inspiration(id: 'p$i', palette: const [0xFFD0202A]),
          Uint8List(1),
        );
      }
      expect(first.read(inspirationProvider).photos, hasLength(3));
      await n.remove('p0');
      await n.toggleTag(StyleTag.street);
      await n.toggleTag(StyleTag.classic);
      await n.toggleTag(StyleTag.street);
      first.dispose();

      final second = open();
      addTearDown(second.dispose);
      final s = second.read(inspirationProvider);
      expect(s.photos.map((p) => p.id), ['p1', 'p2']);
      expect(s.tags, {StyleTag.classic});
      expect(await store.photo('p0'), isNull);
    });
  });
}
