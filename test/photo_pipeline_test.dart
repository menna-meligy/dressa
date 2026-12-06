import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dressa/closet/photo_processing.dart';

void main() {
  testWidgets('a real photo is shrunk and its colour read', (tester) async {
    await tester.runAsync(() async {
      // A 1200x900 "photo": white wall, sage garment in the middle.
      final recorder = ui.PictureRecorder();
      Canvas(recorder)
        ..drawRect(
          const Rect.fromLTWH(0, 0, 1200, 900),
          Paint()..color = const Color(0xFFFFFFFF),
        )
        ..drawRect(
          const Rect.fromLTWH(200, 100, 800, 700),
          Paint()..color = const Color(0xFF4F6B5A),
        );
      final image = await recorder.endRecording().toImage(1200, 900);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);

      final photo = await processPhoto(png!.buffer.asUint8List());

      final stored = await decodeImageFromList(photo.png);
      expect(stored.width, 600);
      expect(stored.height, 450);
      expect(photo.color, 0xFF4F6B5A);
    });
  });

  testWidgets('bytes that are not an image are rejected', (tester) async {
    await tester.runAsync(() async {
      await expectLater(
        processPhoto(Uint8List.fromList([1, 2, 3, 4, 5])),
        throwsA(anything),
      );
    });
  });
}
