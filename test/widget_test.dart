import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dressa/theme/mood.dart';
import 'package:dressa/theme/app_colors.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  const c = AppColors.light;

  test('every mood accent is readable under button text', () {
    for (final m in Mood.values) {
      expect(
        _contrast(m.accent, c.surface),
        greaterThanOrEqualTo(4.5),
        reason: m.label,
      );
    }
  });

  test('text colours are readable on both backgrounds', () {
    for (final bg in [c.paper, c.surface]) {
      expect(_contrast(c.ink, bg), greaterThanOrEqualTo(7));
      expect(_contrast(c.inkSoft, bg), greaterThanOrEqualTo(4.5));
      expect(_contrast(c.accent, bg), greaterThanOrEqualTo(4.5));
    }
  });
}
