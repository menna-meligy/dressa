import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart' hide Category;

import '../closet/closet_item.dart';

/// Where a piece sits on the mirror, in fractions of the mirror's width
/// and height: horizontal centre, top edge, and width. Height follows
/// from the piece's own shape unless [fitHeight] asks for a length.
@immutable
class Placement {
  const Placement({
    required this.cx,
    required this.top,
    required this.width,
    this.angle = 0,
    this.fitHeight,
  });

  final double cx;
  final double top;
  final double width;

  /// How far the piece leans with the body, in radians, turning about
  /// the middle of its top edge. Zero when standing straight.
  final double angle;

  /// The length the body offers this piece, as a fraction of the
  /// mirror's height: shoulders to hips for a top, hips to ankles for
  /// trousers. The piece is stretched or squeezed toward it, within
  /// [fitStretch], so a long torso gets a longer top. Null leaves the
  /// piece at its own proportions.
  final double? fitHeight;

  @override
  bool operator ==(Object other) =>
      other is Placement &&
      other.cx == cx &&
      other.top == top &&
      other.width == width &&
      other.angle == angle &&
      other.fitHeight == fitHeight;

  @override
  int get hashCode => Object.hash(cx, top, width, angle, fitHeight);

  @override
  String toString() => 'Placement($cx, $top, $width, $angle, $fitHeight)';
}

/// How much a piece may be stretched or squeezed lengthways to fit the
/// body. Outside this range the target is ignored: a skirt is not pulled
/// down to the ankles because trousers would reach them.
const fitStretch = (min: 0.8, max: 1.3);

/// The height to draw a piece at, in pixels, given its natural height
/// at the placed width and the length the body offers.
double fittedHeight(double natural, double? target) {
  if (target == null || natural <= 0) return natural;
  final stretch = target / natural;
  if (stretch < fitStretch.min || stretch > fitStretch.max) return natural;
  return target;
}

/// The furthest a piece leans. Past this the tracker has usually lost
/// the body, and a garment at that angle looks wrong anyway.
const maxLean = 0.6;

/// Where pieces go when there is no body to follow: roughly where they
/// would sit on someone standing centred in the frame.
Placement defaultPlacement(Category c) => switch (c) {
  Category.outerwear => const Placement(cx: 0.5, top: 0.20, width: 0.62),
  Category.top => const Placement(cx: 0.5, top: 0.22, width: 0.52),
  Category.dress => const Placement(cx: 0.5, top: 0.22, width: 0.50),
  Category.bottom => const Placement(cx: 0.5, top: 0.48, width: 0.44),
  Category.shoes => const Placement(cx: 0.5, top: 0.84, width: 0.34),
  Category.bag => const Placement(cx: 0.80, top: 0.50, width: 0.22),
  // A tie or scarf sits at the collar.
  Category.accessory => const Placement(cx: 0.5, top: 0.19, width: 0.20),
};

/// Back-to-front drawing order, so a coat covers a top and a top covers
/// a waistband.
const drawOrder = [
  Category.shoes,
  Category.bottom,
  Category.dress,
  Category.top,
  Category.outerwear,
  Category.accessory,
  Category.bag,
];

/// The body points the mirror follows, in fractions of the mirror's
/// width and height. Ankles and wrist are optional: they are often out
/// of frame.
@immutable
class BodyPose {
  const BodyPose({
    required this.leftShoulder,
    required this.rightShoulder,
    required this.leftHip,
    required this.rightHip,
    this.leftAnkle,
    this.rightAnkle,
    this.wrist,
  });

  final Offset leftShoulder;
  final Offset rightShoulder;
  final Offset leftHip;
  final Offset rightHip;
  final Offset? leftAnkle;
  final Offset? rightAnkle;
  final Offset? wrist;

  /// Moves [t] of the way from this pose to [next]. Used to smooth out
  /// frame-to-frame jitter so pieces don't shiver on the body.
  BodyPose toward(BodyPose next, double t) => BodyPose(
    leftShoulder: Offset.lerp(leftShoulder, next.leftShoulder, t)!,
    rightShoulder: Offset.lerp(rightShoulder, next.rightShoulder, t)!,
    leftHip: Offset.lerp(leftHip, next.leftHip, t)!,
    rightHip: Offset.lerp(rightHip, next.rightHip, t)!,
    leftAnkle: next.leftAnkle == null
        ? null
        : Offset.lerp(leftAnkle ?? next.leftAnkle, next.leftAnkle, t),
    rightAnkle: next.rightAnkle == null
        ? null
        : Offset.lerp(rightAnkle ?? next.rightAnkle, next.rightAnkle, t),
    wrist: next.wrist == null
        ? null
        : Offset.lerp(wrist ?? next.wrist, next.wrist, t),
  );
}

/// Where each kind of piece sits on a detected body.
///
/// Everything is measured in shoulder widths and torso lengths, so it
/// scales as she steps toward or away from the mirror. The multipliers
/// allow for sleeves and drape: a top is wider than the shoulders that
/// carry it.
///
/// [box] is the mirror's size. It is needed to measure the lean of the
/// shoulders and hips, because the pose is in fractions and the mirror
/// is taller than it is wide. Pieces on the upper body lean with the
/// shoulders; a bottom leans with the hips.
Placement placementOnBody(
  Category c,
  BodyPose p, {
  Size box = const Size(1, 1),
}) {
  final shoulders = (p.leftShoulder + p.rightShoulder) / 2;
  final hips = (p.leftHip + p.rightHip) / 2;
  final shoulderW = (p.leftShoulder.dx - p.rightShoulder.dx).abs();
  final hipW = (p.leftHip.dx - p.rightHip.dx).abs();
  final torso = hips.dy - shoulders.dy;

  // The tilt of the line from the point on the left of the picture to
  // the one on the right, so it reads the same mirrored or not.
  double lean(Offset a, Offset b) {
    final l = a.dx <= b.dx ? a : b, r = a.dx <= b.dx ? b : a;
    final angle = math.atan2(
      (r.dy - l.dy) * box.height,
      (r.dx - l.dx) * box.width,
    );
    return angle.clamp(-maxLean, maxLean);
  }

  final upper = lean(p.leftShoulder, p.rightShoulder);
  final lower = lean(p.leftHip, p.rightHip);

  switch (c) {
    case Category.top:
      return Placement(
        cx: shoulders.dx,
        top: shoulders.dy - 0.12 * torso,
        width: shoulderW * 1.7,
        angle: upper,
        // From just above the shoulders to just past the hips.
        fitHeight: torso * 1.27,
      );
    case Category.outerwear:
      return Placement(
        cx: shoulders.dx,
        top: shoulders.dy - 0.15 * torso,
        width: shoulderW * 1.95,
        angle: upper,
      );
    case Category.dress:
      return Placement(
        cx: shoulders.dx,
        top: shoulders.dy - 0.10 * torso,
        width: shoulderW * 1.6,
        angle: upper,
      );
    case Category.bottom:
      final w = hipW * 1.9;
      final l = p.leftAnkle, r = p.rightAnkle;
      final top = hips.dy - 0.15 * torso;
      return Placement(
        cx: hips.dx,
        top: top,
        width: w > shoulderW * 1.1 ? w : shoulderW * 1.1,
        angle: lower,
        // Full-length trousers reach the ankles. Shorter bottoms fall
        // outside the stretch range and keep their own length.
        fitHeight: l == null || r == null ? null : (l.dy + r.dy) / 2 - top,
      );
    case Category.shoes:
      final l = p.leftAnkle, r = p.rightAnkle;
      if (l == null || r == null) {
        // Feet out of frame: below the hips by about a leg's length.
        return Placement(
          cx: hips.dx,
          top: hips.dy + 1.5 * torso,
          width: shoulderW * 1.2,
        );
      }
      return Placement(
        cx: (l.dx + r.dx) / 2,
        top: (l.dy + r.dy) / 2 - 0.03,
        width: shoulderW * 1.2,
      );
    case Category.bag:
      final w = p.wrist;
      return Placement(
        cx: w?.dx ?? shoulders.dx + shoulderW,
        top: w?.dy ?? hips.dy,
        width: shoulderW * 0.7,
      );
    case Category.accessory:
      // Ties and scarves hang from the neck, between the shoulders.
      return Placement(
        cx: shoulders.dx,
        top: shoulders.dy - 0.10 * torso,
        width: shoulderW * 0.55,
        angle: upper,
      );
  }
}

/// Converts a point in a camera image (fractions of the image) to a
/// point in the box showing it (fractions of the box), when the image is
/// scaled to cover the box and centred, so its overflow is cropped.
Offset coverMap(Offset point, Size image, Size box) {
  final scale = (box.width / image.width) > (box.height / image.height)
      ? box.width / image.width
      : box.height / image.height;
  final shownW = image.width * scale, shownH = image.height * scale;
  final x = point.dx * shownW - (shownW - box.width) / 2;
  final y = point.dy * shownH - (shownH - box.height) / 2;
  return Offset(x / box.width, y / box.height);
}


/// Steadies a stream of numbers that jitter: slow, small movements are
/// smoothed hard, fast ones are let through so the output keeps up.
/// (The "one euro" filter of Casiez, Roussel and Vogel, 2012.)
class OneEuro {
  OneEuro({this.minCutoff = 1.2, this.beta = 6.0, this.dCutoff = 1.0});

  /// Lower is steadier while still.
  final double minCutoff;

  /// Higher follows fast movement more closely.
  final double beta;
  final double dCutoff;

  double? _x, _dx;

  static double _alpha(double cutoff, double dt) {
    final tau = 1 / (2 * math.pi * cutoff);
    return 1 / (1 + tau / dt);
  }

  /// The steadied value for a reading [x] taken [dt] seconds after the
  /// last one.
  double filter(double x, double dt) {
    final last = _x;
    if (last == null || dt <= 0) {
      _x = x;
      _dx = 0;
      return x;
    }
    final rawD = (x - last) / dt;
    final ad = _alpha(dCutoff, dt);
    final d = ad * rawD + (1 - ad) * (_dx ?? 0);
    final a = _alpha(minCutoff + beta * d.abs(), dt);
    final out = a * x + (1 - a) * last;
    _x = out;
    _dx = d;
    return out;
  }
}

/// Steadies a tracked body from frame to frame, so pieces glide with her
/// instead of shivering, without trailing behind when she moves.
class PoseSmoother {
  final _filters = <String, OneEuro>{};
  Duration? _last;

  Offset _point(String key, Offset p, double dt) => Offset(
    (_filters['$key.x'] ??= OneEuro()).filter(p.dx, dt),
    (_filters['$key.y'] ??= OneEuro()).filter(p.dy, dt),
  );

  Offset? _optional(String key, Offset? p, double dt) {
    if (p == null) {
      // Out of view: start afresh when it comes back.
      _filters
        ..remove('$key.x')
        ..remove('$key.y');
      return null;
    }
    return _point(key, p, dt);
  }

  /// The steadied pose for a reading taken at [at] (any steadily rising
  /// clock). A null [pose] means the body was lost: the smoother forgets
  /// where it was.
  BodyPose? add(BodyPose? pose, Duration at) {
    if (pose == null) {
      reset();
      return null;
    }
    final last = _last;
    final dt = last == null ? 0.0 : (at - last).inMicroseconds / 1e6;
    _last = at;
    return BodyPose(
      leftShoulder: _point('ls', pose.leftShoulder, dt),
      rightShoulder: _point('rs', pose.rightShoulder, dt),
      leftHip: _point('lh', pose.leftHip, dt),
      rightHip: _point('rh', pose.rightHip, dt),
      leftAnkle: _optional('la', pose.leftAnkle, dt),
      rightAnkle: _optional('ra', pose.rightAnkle, dt),
      wrist: _optional('w', pose.wrist, dt),
    );
  }

  void reset() {
    _filters.clear();
    _last = null;
  }
}
