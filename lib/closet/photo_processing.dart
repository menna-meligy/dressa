import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'auto_tags.dart';
import 'background_removal.dart';
import 'closet_item.dart';
import 'segmenter.dart';

/// A photo made ready for the closet: shrunk for storage, with its
/// dominant colour read off.
class ProcessedPhoto {
  const ProcessedPhoto({
    required this.png,
    required this.color,
    required this.palette,
    this.cutPng,
    this.cutColor,
    this.pieces = const [],
    this.pair = false,
    this.aspect = 0.75,
    this.cutAspect,
    this.tags = const AutoTags(
      Category.top,
      Warmth.medium,
      Formality.casual,
      recognised: false,
    ),
  });

  final Uint8List png;

  /// The dominant colour, as 0xAARRGGBB.
  final int color;

  /// The three most common colours, most common first.
  final List<int> palette;

  /// The subject with its background removed and cropped to fit, or
  /// null if that wasn't asked for or the background wasn't plain.
  final Uint8List? cutPng;

  /// The subject's own dominant colour, when [cutPng] is set.
  final int? cutColor;

  /// When the photo holds several separate pieces, each one on its own.
  /// Empty for a single-piece photo.
  final List<ProcessedPhoto> pieces;

  /// Width divided by height of [png], and of [cutPng] when set.
  final double aspect;
  final double? cutAspect;

  /// Type, warmth and dressiness worked out from the photo.
  final AutoTags tags;

  /// True when the two [pieces] look like a pair that belongs together,
  /// such as shoes, and should stay one item.
  final bool pair;
}

const _storedWidth = 600;

/// Shrinks [bytes] to at most [_storedWidth] wide and finds its main
/// colours. With [cutOut], also tries to remove a plain background; the
/// result is in [ProcessedPhoto.cutPng] when that worked. Throws if the
/// bytes are not a readable image.
Future<ProcessedPhoto> processPhoto(
  Uint8List bytes, {
  bool cutOut = false,
}) async {
  // Only calls that work on every platform, the web included, are used
  // here: decode by codec, read pixels, encode from pixels.
  var stored = await _decode(bytes);
  if (stored.width > _storedWidth) {
    stored.dispose();
    stored = await _decode(bytes, width: _storedWidth);
  }
  final png = await stored.toByteData(format: ui.ImageByteFormat.png);
  final raw = await stored.toByteData(format: ui.ImageByteFormat.rawRgba);
  final rgba = raw!.buffer.asUint8List();
  final width = stored.width, height = stored.height;
  stored.dispose();

  final palette = topColors(rgba, width, height);

  Uint8List? cutPng;
  int? cutColor;
  double? cutAspect;
  AutoTags? tags;
  final pieces = <ProcessedPhoto>[];
  var pair = false;
  if (cutOut) {
    // The segmentation model where there is one; otherwise, or if it
    // finds no clear subject, the simpler border-based method.
    final mask = await segmentSubject(rgba, width, height);
    final cut =
        (mask == null ? null : cutOutFromMask(rgba, width, height, mask)) ??
        removeBackground(rgba, width, height);
    if (cut != null) {
      cutPng = await _encodePng(cut.rgba, cut.width, cut.height);
      cutAspect = cut.width / cut.height;
      tags = inferTags(
        await classifyClothing(cut.rgba, cut.width, cut.height),
        aspect: cutAspect,
      );
      // Transparent pixels are skipped, so this is the garment's colour
      // alone, with no wall in it.
      cutColor = topColors(
        cut.rgba,
        cut.width,
        cut.height,
        count: 1,
      ).firstOrNull;

      // Small islands are kept at first: a tie or a scarf is far smaller
      // than the shirt beside it. Whether each one is a real piece is
      // decided below, once it has been looked at.
      final found = splitPieces(cut, minShare: 0.03);
      if (found.length > 1) {
        final areas = [for (final f in found) solidArea(f)];
        final biggest = areas.reduce((a, b) => a > b ? a : b);
        final guesses = <PieceGuess>[];
        for (var i = 0; i < found.length; i++) {
          final f = found[i];
          guesses.add((
            tags: inferTags(
              await classifyClothing(f.rgba, f.width, f.height),
              aspect: f.width / f.height,
              small: areas[i] < biggest * 0.2,
            ),
            aspect: f.width / f.height,
            area: areas[i].toDouble(),
          ));
        }
        final settled = reconcileOutfit(guesses);
        final keep = <int>[
          for (var i = 0; i < found.length; i++)
            if (_isRealPiece(areas[i] >= biggest * 0.2, guesses[i], settled[i]))
              i,
        ];
        if (keep.length > 1) {
          pair = looksLikePair([for (final i in keep) found[i]]);
          for (final i in keep) {
            final part = found[i];
            final partPalette = topColors(part.rgba, part.width, part.height);
            pieces.add(
              ProcessedPhoto(
                png: png!.buffer.asUint8List(),
                color: partPalette.firstOrNull ?? 0xFF808080,
                palette: partPalette,
                cutPng: await _encodePng(part.rgba, part.width, part.height),
                cutColor: partPalette.firstOrNull,
                aspect: width / height,
                cutAspect: part.width / part.height,
                tags: settled[i],
              ),
            );
          }
        }
      }
    }
  }

  return ProcessedPhoto(
    png: png!.buffer.asUint8List(),
    color: palette.firstOrNull ?? 0xFF808080,
    palette: palette,
    cutPng: cutPng,
    cutColor: cutColor,
    pieces: pieces,
    pair: pair,
    aspect: width / height,
    cutAspect: cutAspect,
    // No cut-out: judge the whole photo.
    tags:
        tags ??
        (cutOut
            ? inferTags(
                await classifyClothing(rgba, width, height),
                aspect: width / height,
              )
            : inferTags(const [], aspect: width / height)),
  );
}

Future<ui.Image> _decode(Uint8List bytes, {int? width}) async {
  final codec = await ui.instantiateImageCodec(bytes, targetWidth: width);
  final image = (await codec.getNextFrame()).image;
  codec.dispose();
  return image;
}

/// Encodes straight-alpha RGBA pixels as a PNG.
Future<Uint8List> _encodePng(Uint8List rgba, int width, int height) async {
  // The engine reads raw pixels as premultiplied, so semi-transparent
  // edge pixels are scaled by their alpha first.
  final pre = Uint8List.fromList(rgba);
  for (var i = 0; i < pre.length; i += 4) {
    final a = pre[i + 3];
    if (a == 255) continue;
    pre[i] = pre[i] * a ~/ 255;
    pre[i + 1] = pre[i + 1] * a ~/ 255;
    pre[i + 2] = pre[i + 2] * a ~/ 255;
  }
  final done = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    pre,
    width,
    height,
    ui.PixelFormat.rgba8888,
    done.complete,
  );
  final image = await done.future;
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return png!.buffer.asUint8List();
}

/// The most common colour in the middle of an RGBA image, as 0xAARRGGBB.
int dominantColor(Uint8List rgba, int width, int height) =>
    topColors(rgba, width, height, count: 1).firstOrNull ?? 0xFF808080;

/// The [count] most common colours in the middle of an RGBA image, most
/// common first, as 0xAARRGGBB. Empty if the middle is fully transparent.
///
/// Only the central half is counted, because the subject is usually
/// centred and the edges are usually wall, floor or hanger. Colours are
/// grouped into coarse buckets so slightly different shades of the same
/// fabric count together, then each winning bucket is averaged.
List<int> topColors(Uint8List rgba, int width, int height, {int count = 3}) {
  final counts = <int, int>{};
  final sums = <int, List<int>>{};

  for (var y = height ~/ 4; y < height - height ~/ 4; y++) {
    for (var x = width ~/ 4; x < width - width ~/ 4; x++) {
      final i = (y * width + x) * 4;
      if (rgba[i + 3] < 128) continue; // transparent: not part of the piece
      final r = rgba[i], g = rgba[i + 1], b = rgba[i + 2];
      final key = (r >> 4) << 8 | (g >> 4) << 4 | (b >> 4);
      counts[key] = (counts[key] ?? 0) + 1;
      final s = sums.putIfAbsent(key, () => [0, 0, 0]);
      s[0] += r;
      s[1] += g;
      s[2] += b;
    }
  }

  // Sorted by count, then by key so equal counts always order the same.
  final ranked = counts.entries.toList()
    ..sort((a, b) {
      final byCount = b.value.compareTo(a.value);
      return byCount != 0 ? byCount : a.key.compareTo(b.key);
    });
  return [
    for (final e in ranked.take(count))
      0xFF000000 |
          (sums[e.key]![0] ~/ e.value) << 16 |
          (sums[e.key]![1] ~/ e.value) << 8 |
          (sums[e.key]![2] ~/ e.value),
  ];
}

/// Whether an island found in a photo is a piece worth adding. Big ones
/// always are. A small one counts only if it looks like something small
/// that is worn: recognised as an accessory, bag or shoe, or an
/// unrecognised sliver as long and thin as a tie or a scarf. A roundish
/// blob that nothing recognised is most likely a shadow or a button.
bool _isRealPiece(bool big, PieceGuess guess, AutoTags settled) {
  if (big) return true;
  if (guess.tags.recognised) {
    return const {
      Category.accessory,
      Category.bag,
      Category.shoes,
    }.contains(guess.tags.category);
  }
  return guess.aspect < 0.5 || guess.aspect > 1.9;
}
