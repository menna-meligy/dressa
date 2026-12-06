import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:dressa/closet/background_removal.dart';
import 'package:dressa/closet/closet_item.dart';
import 'package:dressa/engine/outfit_engine.dart';
import 'package:dressa/engine/wishlist.dart';
import 'package:dressa/state/check_in.dart';
import 'package:dressa/theme/mood.dart';
import 'package:dressa/weather/weather.dart';

/// A closet of [n] pieces spread over every category, with varied
/// colours, warmth and dressiness.
List<ClosetItem> bigCloset(int n) {
  final r = Random(7);
  return [
    for (var i = 0; i < n; i++)
      ClosetItem(
        id: 'i$i',
        category: Category.values[i % Category.values.length],
        warmth: Warmth.values[r.nextInt(3)],
        formality: Formality.values[r.nextInt(3)],
        color: 0xFF000000 | r.nextInt(0xFFFFFF),
        createdAt: DateTime(2026),
      ),
  ];
}

int millis(void Function() body, {int runs = 5}) {
  body(); // warm up
  final watch = Stopwatch()..start();
  for (var i = 0; i < runs; i++) {
    body();
  }
  return watch.elapsedMilliseconds ~/ runs;
}

void main() {
  const request = OutfitRequest(
    mood: Mood.bold,
    occasion: Occasion.party,
    band: Band.cold,
    palette: PaletteChoice.brights,
  );

  test('outfits for a 300-piece closet come back within a frame or two', () {
    final closet = bigCloset(300);
    final ms = millis(() => suggestOutfits(closet, request));
    // ignore: avoid_print
    print('suggestOutfits, 300 pieces: ${ms}ms');
    expect(suggestOutfits(closet, request), hasLength(3));
    expect(ms, lessThan(50));
  });

  test('a 1000-piece closet is still quick', () {
    final closet = bigCloset(1000);
    final ms = millis(() => suggestOutfits(closet, request), runs: 3);
    // ignore: avoid_print
    print('suggestOutfits, 1000 pieces: ${ms}ms');
    expect(ms, lessThan(400));
  });

  test('the wishlist for a 1000-piece closet is instant', () {
    final closet = bigCloset(1000);
    final ms = millis(() => findGaps(closet));
    // ignore: avoid_print
    print('findGaps, 1000 pieces: ${ms}ms');
    expect(ms, lessThan(20));
  });

  test('cutting out and splitting a full-size photo is quick', () {
    // 600x800, the size photos are stored at: two garments on a wall.
    const w = 600, h = 800;
    final rgba = Uint8List(w * h * 4);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final left = x > 60 && x < 270 && y > 100 && y < 700;
        final right = x > 330 && x < 540 && y > 100 && y < 700;
        rgba.setAll((y * w + x) * 4, [
          if (left) ...[
            110,
            42,
            69,
          ] else if (right) ...[
            40,
            70,
            160,
          ] else ...[
            240,
            238,
            232,
          ],
          255,
        ]);
      }
    }
    late CutOut cut;
    final cutMs = millis(() => cut = removeBackground(rgba, w, h)!, runs: 3);
    final splitMs = millis(() => splitPieces(cut), runs: 3);
    // ignore: avoid_print
    print('removeBackground 600x800: ${cutMs}ms, splitPieces: ${splitMs}ms');
    expect(splitPieces(cut), hasLength(2));
    expect(cutMs, lessThan(300));
    expect(splitMs, lessThan(300));
  });
}
