// Fit eval harness for the AI factory. Property tests over golden poses (factory/evals/fit_cases.json):
// whatever the pose, a garment must sit on the body it is meant for. A model-written fix that
// "passes the unit tests" but breaks one of these is rejected by the verifier.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:dressa/closet/closet_item.dart';
import 'package:dressa/mirror/placement.dart';

Offset o(List p) => Offset((p[0] as num).toDouble(), (p[1] as num).toDouble());

BodyPose pose(Map m, {bool flip = false, double scale = 1}) {
  Offset f(List? p) {
    if (p == null) return Offset.zero;
    var v = o(p);
    v = Offset(0.5 + (v.dx - 0.5) * scale, 0.5 + (v.dy - 0.5) * scale);
    return flip ? Offset(1 - v.dx, v.dy) : v;
  }

  return BodyPose(
    leftShoulder: f(m['ls']), rightShoulder: f(m['rs']),
    leftHip: f(m['lh']), rightHip: f(m['rh']),
    leftAnkle: m['la'] == null ? null : f(m['la']),
    rightAnkle: m['ra'] == null ? null : f(m['ra']),
  );
}

void main() {
  final cases = jsonDecode(File('factory/evals/fit_cases.json').readAsStringSync());
  final poses = cases['poses'] as Map;
  final cats = (cases['categories'] as List).map((n) => Category.values.byName(n)).toList();

  for (final e in poses.entries) {
    for (final c in cats) {
      final base = pose(e.value);
      final mid = (base.leftShoulder.dx + base.rightShoulder.dx) / 2;
      final shoulderW = (base.leftShoulder.dx - base.rightShoulder.dx).abs();
      final p = placementOnBody(c, base);

      test('fit/${e.key}/${c.name}: centred on the body', () {
        expect(p.cx, closeTo(mid, 0.02 + shoulderW * 0.15));
      });
      test('fit/${e.key}/${c.name}: wider than shoulders but not absurd', () {
        expect(p.width, greaterThan(shoulderW * 0.9));
        expect(p.width, lessThan(shoulderW * 3.0));
      });
      test('fit/${e.key}/${c.name}: starts near the shoulders, not at the head or the knees', () {
        final sy = base.leftShoulder.dy;
        if (c != Category.bottom) {
          expect(p.top, greaterThan(sy - 0.25));
          expect(p.top, lessThan(sy + 0.05));
        } else {
          expect(p.top, greaterThan(sy));
        }
      });
      test('fit/${e.key}/${c.name}: mirror-flip gives the mirrored placement', () {
        final q = placementOnBody(c, pose(e.value, flip: true));
        expect(q.width, closeTo(p.width, 1e-6));
        expect(q.cx, closeTo(1 - p.cx, 1e-6));
        expect(q.top, closeTo(p.top, 1e-6));
      });
      test('fit/${e.key}/${c.name}: stepping back scales the piece with the body', () {
        final small = pose(e.value, scale: 0.5);
        final q = placementOnBody(c, small);
        expect(q.width, closeTo(p.width * 0.5, 0.01));
      });
    }
  }
}
