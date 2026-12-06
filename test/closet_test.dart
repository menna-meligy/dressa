import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dressa/closet/closet_item.dart';
import 'package:dressa/closet/closet_state.dart';
import 'package:dressa/closet/closet_store.dart';
import 'package:dressa/closet/photo_processing.dart';

ClosetItem _item(String id) => ClosetItem(
  id: id,
  category: Category.outerwear,
  warmth: Warmth.warm,
  formality: Formality.smart,
  color: 0xFFC19A6B,
  createdAt: DateTime(2026, 11, 11),
);

/// A [size]x[size] RGBA image: [edge] colour with a centred square of
/// [centre] covering the middle half.
Uint8List _image(int size, List<int> edge, List<int> centre) {
  final out = Uint8List(size * size * 4);
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final inside =
          x >= size ~/ 4 &&
          x < size - size ~/ 4 &&
          y >= size ~/ 4 &&
          y < size - size ~/ 4;
      out.setAll((y * size + x) * 4, [...(inside ? centre : edge), 255]);
    }
  }
  return out;
}

void main() {
  test('an item survives being saved and read back', () {
    final back = ClosetItem.fromJson(_item('a').toJson());
    expect(back.id, 'a');
    expect(back.category, Category.outerwear);
    expect(back.warmth, Warmth.warm);
    expect(back.formality, Formality.smart);
    expect(back.color, 0xFFC19A6B);
    expect(back.createdAt, DateTime(2026, 11, 11));
  });

  test(
    'adding and removing pieces updates the closet and its photos',
    () async {
      final store = MemoryClosetStore();
      final container = ProviderContainer(
        overrides: [closetStoreProvider.overrideWithValue(store)],
      );
      addTearDown(container.dispose);
      final closet = container.read(closetProvider.notifier);

      await closet.add(_item('a'), Uint8List.fromList([1, 2, 3]));
      await closet.add(_item('b'), Uint8List.fromList([4]));
      expect(container.read(closetProvider).map((i) => i.id), ['a', 'b']);
      expect(await store.photo('a'), [1, 2, 3]);

      await closet.remove('a');
      expect(container.read(closetProvider).map((i) => i.id), ['b']);
      expect(await store.photo('a'), isNull);
    },
  );

  test('dominant colour comes from the centre, not the background', () {
    // White wall around a accent garment.
    final rgba = _image(16, [255, 255, 255], [110, 42, 69]);
    expect(dominantColor(rgba, 16, 16), 0xFF6E2A45);
  });

  test('a fully transparent image falls back to grey', () {
    expect(dominantColor(Uint8List(8 * 8 * 4), 8, 8), 0xFF808080);
  });
}
