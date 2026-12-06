import 'dart:typed_data';

/// No model on this platform: the caller falls back to the simpler
/// border-based cut-out.
Future<Uint8List?> segmentSubject(
  Uint8List rgba,
  int width,
  int height,
) async => null;

Future<void> warmUpSegmenter() async {}

/// No classifier on this platform: the caller falls back to judging by
/// shape alone.
Future<List<(String id, double p)>> classifyClothing(
  Uint8List rgba,
  int width,
  int height,
) async => const [];
