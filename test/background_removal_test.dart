import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dressa/closet/background_removal.dart';
import 'package:dressa/closet/closet_item.dart';
import 'package:dressa/closet/photo_processing.dart';

/// A [w]x[h] image painted by [colorAt].
Uint8List paint(int w, int h, List<int> Function(int x, int y) colorAt) {
  final out = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      out.setAll((y * w + x) * 4, [...colorAt(x, y), 255]);
    }
  }
  return out;
}

const wall = [240, 238, 232];
const garment = [110, 42, 69];

void main() {
  test('cuts a garment out of a plain wall and crops to it', () {
    // 40x40 wall, garment occupying x 10-29, y 8-31.
    final rgba = paint(
      40,
      40,
      (x, y) => x >= 10 && x < 30 && y >= 8 && y < 32 ? garment : wall,
    );
    final cut = removeBackground(rgba, 40, 40)!;
    // Subject is 20x24, plus 2 pixels of padding each side.
    expect([cut.width, cut.height], [24, 28]);
    int alpha(int x, int y) => cut.rgba[(y * cut.width + x) * 4 + 3];
    expect(alpha(0, 0), 0, reason: 'wall is transparent');
    expect(alpha(12, 14), 255, reason: 'garment middle is solid');
    expect(alpha(2, 2), 150, reason: 'garment edge is softened');
    expect(
      cut.rgba.sublist((14 * 24 + 12) * 4, (14 * 24 + 12) * 4 + 3),
      garment,
    );
  });

  test('follows a soft shadow gradient on the wall', () {
    // Wall darkens gently from left to right, as under a lamp.
    final rgba = paint(60, 40, (x, y) {
      if (x >= 20 && x < 40 && y >= 10 && y < 30) return garment;
      return [240 - x ~/ 2, 238 - x ~/ 2, 232 - x ~/ 2];
    });
    final cut = removeBackground(rgba, 60, 40)!;
    expect([cut.width, cut.height], [24, 24]);
  });

  test('keeps a white shirt on a white wall when it has an outline', () {
    // White shirt, same colour as the wall, with a grey shadow outline.
    final rgba = paint(40, 40, (x, y) {
      final inBox = x >= 10 && x < 30 && y >= 10 && y < 30;
      final onOutline = inBox && (x == 10 || x == 29 || y == 10 || y == 29);
      return onOutline ? [150, 150, 150] : wall;
    });
    final cut = removeBackground(rgba, 40, 40)!;
    final mid = ((cut.height ~/ 2) * cut.width + cut.width ~/ 2) * 4;
    expect(cut.rgba[mid + 3], 255, reason: 'the fill never reached inside');
  });

  test('declines a busy background', () {
    // Checkerboard of very different colours: no single background.
    final rgba = paint(
      40,
      40,
      (x, y) => [(x * 37) % 256, (y * 91) % 256, ((x + y) * 53) % 256],
    );
    expect(removeBackground(rgba, 40, 40), isNull);
  });

  test('declines when the subject fills the frame or is missing', () {
    expect(removeBackground(paint(40, 40, (_, _) => wall), 40, 40), isNull);
    // Garment touching every edge except a thin strip of wall on top.
    final full = paint(40, 40, (x, y) => y < 1 ? wall : garment);
    expect(removeBackground(full, 40, 40), isNull);
  });

  test('cutOut flag is saved, and old items default to false', () {
    final item = ClosetItem(
      id: 'a',
      category: Category.top,
      warmth: Warmth.light,
      formality: Formality.casual,
      color: 0xFF000000,
      createdAt: DateTime(2026),
      cutOut: true,
    );
    expect(ClosetItem.fromJson(item.toJson()).cutOut, isTrue);
    expect(
      ClosetItem.fromJson(item.toJson()..remove('cutOut')).cutOut,
      isFalse,
    );
  });

  testWidgets('a real photo comes back cut out with its own colour', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      Canvas(recorder)
        ..drawRect(
          const Rect.fromLTWH(0, 0, 600, 800),
          Paint()..color = const Color(0xFFF0EEE8),
        )
        ..drawRect(
          const Rect.fromLTWH(150, 200, 300, 400),
          Paint()..color = const Color(0xFF4F6B5A),
        );
      final image = await recorder.endRecording().toImage(600, 800);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);

      final plain = await processPhoto(png!.buffer.asUint8List());
      expect(plain.cutPng, isNull, reason: 'only when asked');

      final photo = await processPhoto(png.buffer.asUint8List(), cutOut: true);
      expect(photo.cutPng, isNotNull);
      expect(photo.cutColor, 0xFF4F6B5A);

      final cut = await decodeImageFromList(photo.cutPng!);
      expect([cut.width, cut.height], [304, 404]);
      final pixels = await cut.toByteData(format: ui.ImageByteFormat.rawRgba);
      expect(pixels!.getUint8(3), 0, reason: 'corner is transparent');
      final mid = (202 * 304 + 152) * 4;
      expect(pixels.getUint8(mid + 3), 255);
      expect(
        [
          pixels.getUint8(mid),
          pixels.getUint8(mid + 1),
          pixels.getUint8(mid + 2),
        ],
        [0x4F, 0x6B, 0x5A],
      );
    });
  });
}
