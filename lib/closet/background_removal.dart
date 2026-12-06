import 'dart:typed_data';

/// The result of cutting a subject out of its background.
class CutOut {
  const CutOut({required this.rgba, required this.width, required this.height});

  /// RGBA pixels, cropped to the subject, background fully transparent.
  final Uint8List rgba;
  final int width;
  final int height;
}

/// Cuts the subject out of a photo taken against a plain background (a
/// wall, a door, a bedsheet). Returns null when the background isn't
/// plain enough to trust, so the caller keeps the original photo.
///
/// How it works: the colour of the photo's border is taken as the
/// background. Starting from every border pixel, the fill spreads to
/// neighbours that are close to that colour. Whatever the fill can't
/// reach is the subject. Because the fill only spreads from the edges,
/// a white shirt on a white wall keeps its middle as long as its outline
/// has some shadow or contrast.
///
/// This runs entirely on the device and needs no model. It is not as
/// good as a trained segmenter on busy backgrounds, which is why it
/// declines rather than guesses.
CutOut? removeBackground(Uint8List rgba, int width, int height) {
  if (width < 8 || height < 8) return null;
  final n = width * height;

  // 1. Walk the border once, in order. A plain background changes
  // smoothly from one border pixel to the next, even when lighting makes
  // it darker on one side; a busy one jumps around.
  const toBackground = 90 * 90;
  const toNeighbour = 22 * 22;

  final ring = <int>[
    for (var x = 0; x < width; x++) x,
    for (var y = 1; y < height; y++) y * width + width - 1,
    for (var x = width - 2; x >= 0; x--) (height - 1) * width + x,
    for (var y = height - 2; y >= 1; y--) y * width,
  ];
  var smooth = 0, sr = 0, sg = 0, sb = 0;
  for (var k = 0; k < ring.length; k++) {
    final i = ring[k] * 4, j = ring[(k + 1) % ring.length] * 4;
    final dr = rgba[i] - rgba[j];
    final dg = rgba[i + 1] - rgba[j + 1];
    final db = rgba[i + 2] - rgba[j + 2];
    if (dr * dr + dg * dg + db * db <= toNeighbour) smooth++;
    sr += rgba[i];
    sg += rgba[i + 1];
    sb += rgba[i + 2];
  }
  // A busy border means there is no single background to remove.
  if (smooth < ring.length * 0.85) return null;
  final br = sr ~/ ring.length, bg = sg ~/ ring.length, bb = sb ~/ ring.length;

  // 2. Flood fill from the border. Two tests keep it from leaking: a
  // pixel must be close to the neighbour it was reached from, so a soft
  // gradient is followed but a hard edge stops it; and it must be
  // loosely like the border overall, so the fill can't creep step by
  // step into something quite different.
  final isBackground = Uint8List(n);
  final stack = Int32List(n);
  var top = 0;

  bool near(int i, int r, int g, int b, int limit) {
    final dr = rgba[i] - r, dg = rgba[i + 1] - g, db = rgba[i + 2] - b;
    return dr * dr + dg * dg + db * db <= limit;
  }

  void seed(int p) {
    if (isBackground[p] == 0 && near(p * 4, br, bg, bb, toBackground)) {
      isBackground[p] = 1;
      stack[top++] = p;
    }
  }

  for (var x = 0; x < width; x++) {
    seed(x);
    seed((height - 1) * width + x);
  }
  for (var y = 0; y < height; y++) {
    seed(y * width);
    seed(y * width + width - 1);
  }

  while (top > 0) {
    final p = stack[--top];
    final i = p * 4;
    final r = rgba[i], g = rgba[i + 1], b = rgba[i + 2];
    final x = p % width;

    void visit(int q) {
      if (isBackground[q] == 0 &&
          near(q * 4, br, bg, bb, toBackground) &&
          near(q * 4, r, g, b, toNeighbour)) {
        isBackground[q] = 1;
        stack[top++] = q;
      }
    }

    if (x > 0) visit(p - 1);
    if (x < width - 1) visit(p + 1);
    if (p >= width) visit(p - width);
    if (p < n - width) visit(p + width);
  }

  // 3. Sanity check and bounding box of what is left.
  var minX = width, minY = height, maxX = -1, maxY = -1, subject = 0;
  for (var p = 0; p < n; p++) {
    if (isBackground[p] == 1) continue;
    subject++;
    final x = p % width, y = p ~/ width;
    if (x < minX) minX = x;
    if (x > maxX) maxX = x;
    if (y < minY) minY = y;
    if (y > maxY) maxY = y;
  }
  // Too little left means the subject matched the background; too much
  // means the fill barely got started. Either way, don't trust it.
  if (subject < n * 0.05 || subject > n * 0.9) return null;

  // 4. Copy the subject out, cropped, with a one-pixel soft edge.
  const pad = 2;
  minX = (minX - pad).clamp(0, width - 1);
  minY = (minY - pad).clamp(0, height - 1);
  maxX = (maxX + pad).clamp(0, width - 1);
  maxY = (maxY + pad).clamp(0, height - 1);
  final w = maxX - minX + 1, h = maxY - minY + 1;
  final out = Uint8List(w * h * 4);

  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final sx = x + minX, sy = y + minY;
      final p = sy * width + sx;
      if (isBackground[p] == 1) continue;
      final onEdge =
          (sx > 0 && isBackground[p - 1] == 1) ||
          (sx < width - 1 && isBackground[p + 1] == 1) ||
          (sy > 0 && isBackground[p - width] == 1) ||
          (sy < height - 1 && isBackground[p + width] == 1);
      final o = (y * w + x) * 4;
      out[o] = rgba[p * 4];
      out[o + 1] = rgba[p * 4 + 1];
      out[o + 2] = rgba[p * 4 + 2];
      out[o + 3] = onEdge ? 150 : 255;
    }
  }
  return CutOut(rgba: out, width: w, height: h);
}

/// Cuts the subject out using a mask from a segmentation model: one
/// byte per pixel, 0 for background to 255 for subject. Returns null
/// when the mask finds almost nothing or almost everything, which means
/// the model had no clear subject.
CutOut? cutOutFromMask(Uint8List rgba, int width, int height, Uint8List mask) {
  final n = width * height;
  if (mask.length != n) return null;

  // The model's mask is soft. Values under ~35% are treated as
  // background and over ~65% as subject, with a smooth ramp between, so
  // edges are neither jagged nor haloed.
  int alphaAt(int p) {
    final a = ((mask[p] - 90) * 255) ~/ 76;
    return a < 0 ? 0 : (a > 255 ? 255 : a);
  }

  var minX = width, minY = height, maxX = -1, maxY = -1, subject = 0;
  for (var p = 0; p < n; p++) {
    if (alphaAt(p) < 128) continue;
    subject++;
    final x = p % width, y = p ~/ width;
    if (x < minX) minX = x;
    if (x > maxX) maxX = x;
    if (y < minY) minY = y;
    if (y > maxY) maxY = y;
  }
  if (subject < n * 0.03 || subject > n * 0.92) return null;

  const pad = 2;
  minX = (minX - pad).clamp(0, width - 1);
  minY = (minY - pad).clamp(0, height - 1);
  maxX = (maxX + pad).clamp(0, width - 1);
  maxY = (maxY + pad).clamp(0, height - 1);
  final w = maxX - minX + 1, h = maxY - minY + 1;
  final out = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final p = (y + minY) * width + x + minX;
      final a = alphaAt(p);
      if (a == 0) continue;
      final o = (y * w + x) * 4;
      out[o] = rgba[p * 4];
      out[o + 1] = rgba[p * 4 + 1];
      out[o + 2] = rgba[p * 4 + 2];
      out[o + 3] = a;
    }
  }
  return CutOut(rgba: out, width: w, height: h);
}

/// Splits a cut-out into its separate pieces: islands of subject with
/// clear background between them, such as a top and trousers laid side
/// by side. Returns the pieces left to right; a single-piece photo
/// returns one. Islands under [minShare] of the biggest one (a button, a
/// stray shadow) are ignored; lower it to keep small things like a tie.
List<CutOut> splitPieces(CutOut cut, {double minShare = 0.2}) {
  final w = cut.width, h = cut.height, n = w * h;
  final label = Int32List(n); // 0 = unvisited or background
  final stack = Int32List(n);
  final areas = <int>[0]; // index = label
  final boxes = <List<int>>[
    [0, 0, 0, 0],
  ]; // minX, minY, maxX, maxY

  bool solid(int p) => cut.rgba[p * 4 + 3] >= 128;

  for (var start = 0; start < n; start++) {
    if (label[start] != 0 || !solid(start)) continue;
    final id = areas.length;
    var top = 0, area = 0;
    var minX = w, minY = h, maxX = -1, maxY = -1;
    label[start] = id;
    stack[top++] = start;
    while (top > 0) {
      final p = stack[--top];
      area++;
      final x = p % w, y = p ~/ w;
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
      void visit(int q) {
        if (label[q] == 0 && solid(q)) {
          label[q] = id;
          stack[top++] = q;
        }
      }

      if (x > 0) visit(p - 1);
      if (x < w - 1) visit(p + 1);
      if (y > 0) visit(p - w);
      if (y < h - 1) visit(p + w);
    }
    areas.add(area);
    boxes.add([minX, minY, maxX, maxY]);
  }

  final largest = areas.reduce((a, b) => a > b ? a : b);
  // Specks are judged against the frame: 1%, or 0.4% when small pieces
  // such as a tie were asked for.
  final speck = minShare < 0.2 ? 0.004 : 0.01;
  // A real piece is at least a fifth the size of the biggest one, and
  // not a speck in the frame.
  final keep = [
    for (var id = 1; id < areas.length; id++)
      if (areas[id] >= largest * minShare && areas[id] >= n * speck) id,
  ];
  if (keep.length <= 1) return [cut];

  keep.sort((a, b) => boxes[a][0].compareTo(boxes[b][0]));
  return [
    for (final id in keep)
      () {
        final b = boxes[id];
        final pw = b[2] - b[0] + 1, ph = b[3] - b[1] + 1;
        final out = Uint8List(pw * ph * 4);
        for (var y = 0; y < ph; y++) {
          for (var x = 0; x < pw; x++) {
            final p = (y + b[1]) * w + x + b[0];
            if (label[p] != id) continue;
            out.setRange(
              (y * pw + x) * 4,
              (y * pw + x) * 4 + 4,
              cut.rgba,
              p * 4,
            );
          }
        }
        return CutOut(rgba: out, width: pw, height: ph);
      }(),
  ];
}

/// How many solid pixels a cut-out has: its real size, not its box.
int solidArea(CutOut c) {
  var n = 0;
  for (var i = 3; i < c.rgba.length; i += 4) {
    if (c.rgba[i] >= 128) n++;
  }
  return n;
}

/// True when two pieces are most likely a pair that belongs together,
/// like shoes: about the same size and about the same colour.
bool looksLikePair(List<CutOut> pieces) {
  if (pieces.length != 2) return false;
  ({int area, int r, int g, int b}) stats(CutOut c) {
    var area = 0, r = 0, g = 0, b = 0;
    for (var i = 0; i < c.rgba.length; i += 4) {
      if (c.rgba[i + 3] < 128) continue;
      area++;
      r += c.rgba[i];
      g += c.rgba[i + 1];
      b += c.rgba[i + 2];
    }
    if (area == 0) return (area: 0, r: 0, g: 0, b: 0);
    return (area: area, r: r ~/ area, g: g ~/ area, b: b ~/ area);
  }

  final a = stats(pieces[0]), b = stats(pieces[1]);
  if (a.area == 0 || b.area == 0) return false;
  final ratio = a.area < b.area ? a.area / b.area : b.area / a.area;
  final dr = a.r - b.r, dg = a.g - b.g, db = a.b - b.b;
  return ratio > 0.6 && dr * dr + dg * dg + db * db < 45 * 45;
}
