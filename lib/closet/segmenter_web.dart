import 'dart:js_interop';
import 'dart:typed_data';

@JS('appSegment')
external JSPromise<JSUint8Array> _segment(
  JSUint8Array rgba,
  int width,
  int height,
);

@JS('appSegmentWarmUp')
external JSPromise<JSBoolean> _warmUp();

/// Finds the subject of a photo with the segmentation model that ships
/// with the web build (see web/segment.js). Returns one byte per pixel,
/// 0 for background to 255 for subject, or null if the model could not
/// run, in which case the caller falls back to the simpler method.
Future<Uint8List?> segmentSubject(Uint8List rgba, int width, int height) async {
  try {
    final mask = (await _segment(rgba.toJS, width, height).toDart).toDart;
    return mask.length == width * height ? mask : null;
  } catch (_) {
    return null;
  }
}

/// Starts loading the model ahead of the first photo.
Future<void> warmUpSegmenter() async {
  try {
    await _warmUp().toDart;
  } catch (_) {}
}

@JS('appClassify')
external JSPromise<JSString> _classify(
  JSUint8Array rgba,
  int width,
  int height,
);

/// What an image classifier thinks the piece is: label ids (ImageNet
/// "wnid"s) with probabilities, likeliest first. Empty if the model
/// could not run.
Future<List<(String id, double p)>> classifyClothing(
  Uint8List rgba,
  int width,
  int height,
) async {
  try {
    final packed = (await _classify(rgba.toJS, width, height).toDart).toDart;
    return [
      for (final part in packed.split(','))
        if (part.contains(':'))
          (part.split(':')[0], double.tryParse(part.split(':')[1]) ?? 0),
    ];
  } catch (_) {
    return const [];
  }
}
