import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:dressa/closet/background_removal.dart';

/// A cut-out canvas with coloured rectangles on transparent background.
CutOut canvas(int w, int h, List<(int, int, int, int, List<int>)> rects) {
  final rgba = Uint8List(w * h * 4);
  for (final (x0, y0, x1, y1, color) in rects) {
    for (var y = y0; y < y1; y++) {
      for (var x = x0; x < x1; x++) {
        rgba.setAll((y * w + x) * 4, [...color, 255]);
      }
    }
  }
  return CutOut(rgba: rgba, width: w, height: h);
}

void main() {
  const red = [200, 30, 40], blue = [30, 60, 190];

  group('cut-out from a model mask', () {
    test('keeps the subject, drops the rest, and crops', () {
      const w = 40, h = 40;
      final rgba = Uint8List(w * h * 4)..fillRange(0, w * h * 4, 200);
      final mask = Uint8List(w * h);
      for (var y = 10; y < 30; y++) {
        for (var x = 8; x < 28; x++) {
          mask[y * w + x] = 255;
        }
      }
      final cut = cutOutFromMask(rgba, w, h, mask)!;
      expect([cut.width, cut.height], [24, 24]);
      expect(cut.rgba[3], 0, reason: 'corner is background');
      expect(cut.rgba[(12 * 24 + 12) * 4 + 3], 255);
    });

    test('soft mask values become soft edges', () {
      const w = 20, h = 20;
      final rgba = Uint8List(w * h * 4);
      final mask = Uint8List(w * h)..fillRange(0, w * h, 0);
      for (var y = 5; y < 15; y++) {
        for (var x = 5; x < 15; x++) {
          mask[y * w + x] = x == 5 ? 128 : 255;
        }
      }
      final cut = cutOutFromMask(rgba, w, h, mask)!;
      final alphas = {for (var i = 3; i < cut.rgba.length; i += 4) cut.rgba[i]};
      expect(alphas, containsAll([0, 255]));
      expect(alphas.any((a) => a > 0 && a < 255), isTrue);
    });

    test('declines an empty or all-over mask', () {
      const w = 20, h = 20;
      final rgba = Uint8List(w * h * 4);
      expect(cutOutFromMask(rgba, w, h, Uint8List(w * h)), isNull);
      expect(
        cutOutFromMask(rgba, w, h, Uint8List(w * h)..fillRange(0, w * h, 255)),
        isNull,
      );
      expect(cutOutFromMask(rgba, w, h, Uint8List(3)), isNull);
    });
  });

  group('splitting a photo into pieces', () {
    test('two separate garments become two pieces, left to right', () {
      final cut = canvas(100, 60, [(60, 5, 95, 55, blue), (5, 5, 40, 55, red)]);
      final pieces = splitPieces(cut);
      expect(pieces, hasLength(2));
      expect(pieces[0].rgba.sublist(0, 3), red, reason: 'left piece first');
      expect(pieces[1].rgba.sublist(0, 3), blue);
      expect([pieces[0].width, pieces[0].height], [35, 50]);
    });

    test('one garment stays one piece', () {
      final cut = canvas(60, 60, [(5, 5, 55, 55, red)]);
      expect(splitPieces(cut), hasLength(1));
    });

    test('a small stray island is not a piece', () {
      final cut = canvas(100, 60, [
        (5, 5, 60, 55, red),
        (90, 5, 94, 9, blue), // a 4x4 speck
      ]);
      expect(splitPieces(cut), hasLength(1));
    });

    test('pieces touching are one piece', () {
      final cut = canvas(100, 60, [
        (5, 5, 50, 55, red),
        (50, 20, 95, 40, blue),
      ]);
      expect(splitPieces(cut), hasLength(1));
    });

    test('each piece carries only its own pixels', () {
      // An L-shaped red piece whose bounding box overlaps the blue one.
      final cut = canvas(100, 60, [
        (5, 5, 20, 55, red),
        (5, 45, 80, 55, red),
        (40, 5, 80, 30, blue),
      ]);
      final pieces = splitPieces(cut);
      expect(pieces, hasLength(2));
      final redPiece = pieces[0];
      for (var i = 0; i < redPiece.rgba.length; i += 4) {
        if (redPiece.rgba[i + 3] == 0) continue;
        expect(redPiece.rgba.sublist(i, i + 3), red);
      }
    });
  });

  group('pairs', () {
    test('two alike pieces are a pair', () {
      final pieces = splitPieces(
        canvas(100, 40, [(5, 5, 40, 35, red), (55, 5, 92, 35, red)]),
      );
      expect(looksLikePair(pieces), isTrue);
    });

    test('different colours are not a pair', () {
      final pieces = splitPieces(
        canvas(100, 40, [(5, 5, 40, 35, red), (55, 5, 92, 35, blue)]),
      );
      expect(looksLikePair(pieces), isFalse);
    });

    test('very different sizes are not a pair', () {
      final pieces = splitPieces(
        canvas(100, 60, [(5, 5, 60, 55, red), (70, 5, 95, 35, red)]),
      );
      expect(pieces, hasLength(2));
      expect(looksLikePair(pieces), isFalse);
    });

    test('three pieces are never a pair', () {
      final pieces = splitPieces(
        canvas(120, 40, [
          (5, 5, 30, 35, red),
          (45, 5, 70, 35, red),
          (85, 5, 110, 35, red),
        ]),
      );
      expect(looksLikePair(pieces), isFalse);
    });
  });
}
