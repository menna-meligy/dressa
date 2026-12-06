import 'package:flutter_test/flutter_test.dart';
import 'package:dressa/closet/auto_tags.dart';
import 'package:dressa/closet/background_removal.dart';
import 'package:dressa/closet/closet_item.dart';

import 'pieces_test.dart' show canvas;

void main() {
  const windsor = 'n04591157', bowTie = 'n02883205', stole = 'n04325704';
  const necklace = 'n03814906', jean = 'n03594734', jersey = 'n03595614';
  const purse = 'n04026417';

  AutoTags tags(List<(String, double)> p, {double aspect = 0.5}) =>
      inferTags(p, aspect: aspect);

  group('accessories', () {
    test('ties, scarves and wraps go to accessories', () {
      for (final id in [windsor, bowTie, stole, necklace]) {
        expect(tags([(id, 0.6)]).category, Category.accessory, reason: id);
      }
    });

    test('bags stay bags and trousers stay bottoms', () {
      expect(tags([(purse, 0.6)]).category, Category.bag);
      expect(tags([(jean, 0.6)]).category, Category.bottom);
      expect(tags([(jersey, 0.6)], aspect: 1).category, Category.top);
    });

    test('a long thin small piece nobody recognised is an accessory', () {
      final t = inferTags(const [], aspect: 0.2, small: true);
      expect(t.category, Category.accessory);
      expect(inferTags(const [], aspect: 0.2).category, Category.bottom);
    });
  });

  group('reconcileOutfit', () {
    AutoTags guess() => inferTags(const [], aspect: 1);
    PieceGuess g(double aspect, double area, [AutoTags? t]) => (
      tags: t ?? inferTags(const [], aspect: aspect),
      aspect: aspect,
      area: area,
    );

    test('blouse, trousers and a tie are told apart by shape and size', () {
      final out = reconcileOutfit([g(1.0, 1000), g(0.45, 1000), g(0.15, 80)]);
      expect(out.map((t) => t.category), [
        Category.top,
        Category.bottom,
        Category.accessory,
      ]);
    });

    test('two unrecognised big pieces become a top and a bottom', () {
      final out = reconcileOutfit([g(0.7, 900), g(1.1, 900)]);
      expect(out.map((t) => t.category), [Category.bottom, Category.top]);
    });

    test('what the classifier recognised is kept', () {
      final out = reconcileOutfit([
        g(1.0, 900, tags([(jean, 0.6)], aspect: 1.0)),
        g(0.45, 900, tags([(jersey, 0.6)], aspect: 0.45)),
      ]);
      expect(out.map((t) => t.category), [Category.bottom, Category.top]);
    });

    test('one piece is left alone', () {
      expect(reconcileOutfit([g(0.45, 900)]).single.category, Category.bottom);
      guess();
    });
  });

  group('splitting keeps small pieces on request', () {
    const red = [200, 30, 40], blue = [30, 60, 190], green = [20, 150, 60];
    // A blouse, trousers, and a thin tie: the tie is ~3% of the biggest.
    final photo = canvas(160, 120, [
      (0, 0, 60, 60, red),
      (70, 0, 120, 100, blue),
      (130, 10, 136, 40, green),
    ]);

    test('by default the tie is dropped as too small', () {
      expect(splitPieces(photo), hasLength(2));
    });

    test('with a lower share the tie is returned as its own piece', () {
      final parts = splitPieces(photo, minShare: 0.03);
      expect(parts, hasLength(3));
      expect(solidArea(parts.last), lessThan(solidArea(parts.first) * 0.2));
    });
  });
}
