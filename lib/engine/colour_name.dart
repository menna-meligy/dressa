import 'package:flutter/painting.dart';

/// The everyday name for a piece's colour, so a notification can say
/// "navy top" instead of showing a photo.
enum ColourName {
  black,
  white,
  grey,
  cream,
  beige,
  brown,
  red,
  orange,
  yellow,
  green,
  teal,
  blue,
  navy,
  purple,
  pink,
}

/// Names a colour given as 0xAARRGGBB.
ColourName colourName(int color) {
  final c = HSLColor.fromColor(Color(color));
  final h = c.hue, s = c.saturation, l = c.lightness;
  if (l < 0.13) return ColourName.black;
  if (s < 0.12) {
    if (l > 0.88) return ColourName.white;
    return ColourName.grey;
  }
  // Pale, warm and barely coloured.
  if (l > 0.8 && s < 0.75 && h >= 20 && h <= 70) return ColourName.cream;
  if (l > 0.9) return ColourName.white;
  if (h >= 15 && h <= 55 && s < 0.45) {
    return l > 0.55 ? ColourName.beige : ColourName.brown;
  }
  if (h >= 10 && h < 45 && l < 0.4) return ColourName.brown;
  if (h < 12 || h >= 345) return l > 0.72 ? ColourName.pink : ColourName.red;
  if (h < 40) return ColourName.orange;
  if (h < 68) return ColourName.yellow;
  if (h < 160) return ColourName.green;
  if (h < 195) return ColourName.teal;
  if (h < 255) return l < 0.3 ? ColourName.navy : ColourName.blue;
  if (h < 295) return ColourName.purple;
  return l < 0.35 ? ColourName.purple : ColourName.pink;
}
