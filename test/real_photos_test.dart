// Runs every photo in test/photos through the app's real photo pipeline
// and writes what came out to build/photo_report, so the result can be
// looked at. Skipped when the folder is empty.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:dressa/closet/photo_processing.dart';

void main() {
  final photos = Directory('test/photos').existsSync()
      ? (Directory('test/photos')
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('.jpg') || f.path.endsWith('.png'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path)))
      : <File>[];

  testWidgets('real photos through the pipeline', (tester) async {
    final out = Directory('build/photo_report')..createSync(recursive: true);
    await tester.runAsync(() async {
      for (final f in photos) {
        final name = f.uri.pathSegments.last.split('.').first;
        final watch = Stopwatch()..start();
        final whole = await processPhoto(f.readAsBytesSync(), cutOut: true);
        final result = whole.pieces.isEmpty || whole.pair
            ? [whole]
            : whole.pieces;
        watch.stop();
        for (var i = 0; i < result.length; i++) {
          final p = result[i];
          File('${out.path}/$name-$i.png').writeAsBytesSync(p.cutPng ?? p.png);
        }
        // ignore: avoid_print
        print(
          '$name: ${result.length} piece(s), '
          'cut=${result.map((p) => p.cutPng != null).toList()}, '
          '${watch.elapsedMilliseconds}ms',
        );
      }
    });
  }, skip: photos.isEmpty);
}
