import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dressa/closet/closet_item.dart';
import 'package:dressa/closet/closet_state.dart';
import 'package:dressa/closet/closet_store.dart';
import 'package:dressa/closet/photo_processing.dart';
import 'package:dressa/mirror/mirror_state.dart';
import 'package:dressa/mirror/placement.dart';

ClosetItem item(String id, Category c) => ClosetItem(
  id: id,
  category: c,
  warmth: Warmth.medium,
  formality: Formality.casual,
  color: 0xFF808080,
  createdAt: DateTime(2026),
);

MirrorPiece piece(String id, Category c) => MirrorPiece.fromCloset(item(id, c));

MirrorPiece shop(String id, Category c) => MirrorPiece.fromShop(
  id: id,
  category: c,
  photo: ProcessedPhoto(
    png: Uint8List.fromList([1]),
    color: 0,
    palette: const [],
    cutPng: Uint8List.fromList([2]),
  ),
);

// Standing centred: shoulders at 30% down, hips at 55%, ankles at 90%.
const body = BodyPose(
  leftShoulder: Offset(0.60, 0.30),
  rightShoulder: Offset(0.40, 0.30),
  leftHip: Offset(0.56, 0.55),
  rightHip: Offset(0.44, 0.55),
  leftAnkle: Offset(0.55, 0.90),
  rightAnkle: Offset(0.45, 0.90),
);

void main() {
  group('placement on a body', () {
    test('a top sits at the shoulders and is wider than them', () {
      final p = placementOnBody(Category.top, body);
      expect(p.cx, closeTo(0.5, 1e-9));
      expect(p.top, lessThan(0.30));
      expect(p.top, greaterThan(0.25));
      expect(p.width, closeTo(0.2 * 1.7, 1e-9));
    });

    test('a coat is wider than a top, and starts a little higher', () {
      final top = placementOnBody(Category.top, body);
      final coat = placementOnBody(Category.outerwear, body);
      expect(coat.width, greaterThan(top.width));
      expect(coat.top, lessThan(top.top));
    });

    test('a bottom starts just above the hips', () {
      final p = placementOnBody(Category.bottom, body);
      expect(p.top, lessThan(0.55));
      expect(p.top, greaterThan(0.50));
      expect(p.cx, closeTo(0.5, 1e-9));
    });

    test('shoes follow the ankles, or sit a leg below the hips', () {
      expect(placementOnBody(Category.shoes, body).top, closeTo(0.87, 1e-9));
      const noFeet = BodyPose(
        leftShoulder: Offset(0.60, 0.30),
        rightShoulder: Offset(0.40, 0.30),
        leftHip: Offset(0.56, 0.55),
        rightHip: Offset(0.44, 0.55),
      );
      expect(
        placementOnBody(Category.shoes, noFeet).top,
        closeTo(0.55 + 1.5 * 0.25, 1e-9),
      );
    });

    test('everything scales when she steps closer', () {
      BodyPose scaled(double k) => BodyPose(
        leftShoulder: Offset(0.5 + 0.1 * k, 0.3),
        rightShoulder: Offset(0.5 - 0.1 * k, 0.3),
        leftHip: Offset(0.5 + 0.06 * k, 0.3 + 0.25 * k),
        rightHip: Offset(0.5 - 0.06 * k, 0.3 + 0.25 * k),
      );
      for (final c in [Category.top, Category.bottom, Category.outerwear]) {
        expect(
          placementOnBody(c, scaled(2)).width,
          closeTo(placementOnBody(c, scaled(1)).width * 2, 1e-9),
          reason: c.name,
        );
      }
    });

    test('she moves sideways and the pieces move with her', () {
      BodyPose shifted(double dx) => BodyPose(
        leftShoulder: body.leftShoulder.translate(dx, 0),
        rightShoulder: body.rightShoulder.translate(dx, 0),
        leftHip: body.leftHip.translate(dx, 0),
        rightHip: body.rightHip.translate(dx, 0),
      );
      expect(
        placementOnBody(Category.top, shifted(0.2)).cx,
        closeTo(0.7, 1e-9),
      );
    });

    test('smoothing moves part of the way to the new pose', () {
      final next = BodyPose(
        leftShoulder: body.leftShoulder.translate(0.1, 0),
        rightShoulder: body.rightShoulder,
        leftHip: body.leftHip,
        rightHip: body.rightHip,
      );
      final s = body.toward(next, 0.4);
      expect(s.leftShoulder.dx, closeTo(0.64, 1e-9));
      expect(s.leftAnkle, isNull, reason: 'ankles left the frame');
    });
  });

  group('camera to mirror mapping', () {
    test('same shape maps straight through', () {
      expect(
        coverMap(
          const Offset(0.25, 0.75),
          const Size(300, 400),
          const Size(600, 800),
        ),
        const Offset(0.25, 0.75),
      );
    });

    test('a wider image is cropped at the sides', () {
      // 800x400 image covering a 400x400 box: only the middle half shows.
      const image = Size(800, 400), box = Size(400, 400);
      expect(
        coverMap(const Offset(0.5, 0.5), image, box),
        const Offset(0.5, 0.5),
      );
      expect(
        coverMap(const Offset(0.25, 0.5), image, box).dx,
        closeTo(0, 1e-9),
      );
      expect(
        coverMap(const Offset(0.75, 0.5), image, box).dx,
        closeTo(1, 1e-9),
      );
    });
  });

  test('every category has a default spot and a draw layer', () {
    for (final c in Category.values) {
      final p = defaultPlacement(c);
      expect(p.cx, inInclusiveRange(0, 1));
      expect(p.width, greaterThan(0));
      expect(drawOrder, contains(c));
    }
    expect(
      drawOrder.indexOf(Category.outerwear),
      greaterThan(drawOrder.indexOf(Category.top)),
      reason: 'a coat is drawn over a top',
    );
  });

  group('mirror state', () {
    late ProviderContainer container;
    late MirrorNotifier mirror;
    MirrorState state() => container.read(mirrorProvider);

    setUp(() {
      container = ProviderContainer(
        overrides: [closetStoreProvider.overrideWithValue(MemoryClosetStore())],
      );
      addTearDown(container.dispose);
      mirror = container.read(mirrorProvider.notifier);
    });

    test('tapping a piece puts it on, tapping again takes it off', () {
      mirror.toggle(piece('t', Category.top));
      expect(state().isWearing('t'), isTrue);
      mirror.toggle(piece('t', Category.top));
      expect(state().wearing, isEmpty);
    });

    test('a second top replaces the first', () {
      mirror.toggle(piece('t1', Category.top));
      mirror.toggle(piece('t2', Category.top));
      expect(state().wearing[Category.top]!.id, 't2');
      expect(state().wearing, hasLength(1));
    });

    test('a dress replaces top and bottom, and the reverse', () {
      mirror.toggle(piece('t', Category.top));
      mirror.toggle(piece('b', Category.bottom));
      mirror.toggle(piece('coat', Category.outerwear));
      mirror.toggle(piece('d', Category.dress));
      expect(state().wearing.keys, {Category.outerwear, Category.dress});
      mirror.toggle(piece('b', Category.bottom));
      expect(state().wearing.keys, {Category.outerwear, Category.bottom});
    });

    test('moving and resizing accumulates, within limits', () {
      mirror.toggle(piece('t', Category.top));
      mirror.adjust(Category.top, dx: 0.1, dy: -0.05, scale: 1.5);
      mirror.adjust(Category.top, dx: 0.1, scale: 1.5);
      final a = state().adjustments[Category.top]!;
      expect(a.dx, closeTo(0.2, 1e-9));
      expect(a.dy, closeTo(-0.05, 1e-9));
      expect(a.scale, closeTo(2.25, 1e-9));
      for (var i = 0; i < 10; i++) {
        mirror.adjust(Category.top, scale: 2);
      }
      expect(state().adjustments[Category.top]!.scale, 3);
    });

    test('swapping a piece resets its nudge', () {
      mirror.toggle(piece('t1', Category.top));
      mirror.adjust(Category.top, dx: 0.3);
      mirror.toggle(piece('t2', Category.top));
      expect(state().adjustments[Category.top], isNull);
    });

    test(
      'a shop piece is worn at once, uses its cut-out, and can be removed',
      () {
        mirror.addShopPiece(shop('s', Category.outerwear));
        expect(state().shopPieces.single.id, 's');
        expect(state().isWearing('s'), isTrue);
        expect(state().shopPieces.single.shopImage, [2]);
        mirror.removeShopPiece('s');
        expect(state().shopPieces, isEmpty);
        expect(state().wearing, isEmpty);
      },
    );

    test('taking everything off keeps shop pieces in the tray', () {
      mirror.addShopPiece(shop('s', Category.top));
      mirror.toggle(piece('b', Category.bottom));
      mirror.clear();
      expect(state().wearing, isEmpty);
      expect(state().shopPieces, hasLength(1));
    });

    test('deleting a closet piece takes it off the mirror', () async {
      final closet = container.read(closetProvider.notifier);
      await closet.add(item('t', Category.top), Uint8List(1));
      mirror.toggle(piece('t', Category.top));
      await closet.remove('t');
      expect(state().wearing, isEmpty);
    });
  });

  group('leaning and fitting with the body', () {
    const box = Size(400, 800);

    test('standing straight, nothing leans', () {
      for (final c in Category.values) {
        expect(placementOnBody(c, body, box: box).angle, 0);
      }
    });

    test('a dropped shoulder tilts the top, not the trousers', () {
      // The shoulder on the right of the picture sits lower.
      const tilted = BodyPose(
        leftShoulder: Offset(0.60, 0.34),
        rightShoulder: Offset(0.40, 0.30),
        leftHip: Offset(0.56, 0.55),
        rightHip: Offset(0.44, 0.55),
      );
      final top = placementOnBody(Category.top, tilted, box: box);
      // 0.04 of 800 down over 0.2 of 400 across: atan(32 / 80).
      expect(top.angle, closeTo(0.3805, 1e-3));
      expect(placementOnBody(Category.outerwear, tilted, box: box).angle, top.angle);
      expect(placementOnBody(Category.bottom, tilted, box: box).angle, 0);
    });

    test('the lean reads the same whichever shoulder is called left', () {
      const a = BodyPose(
        leftShoulder: Offset(0.60, 0.34),
        rightShoulder: Offset(0.40, 0.30),
        leftHip: Offset(0.56, 0.55),
        rightHip: Offset(0.44, 0.55),
      );
      const swapped = BodyPose(
        leftShoulder: Offset(0.40, 0.30),
        rightShoulder: Offset(0.60, 0.34),
        leftHip: Offset(0.44, 0.55),
        rightHip: Offset(0.56, 0.55),
      );
      expect(
        placementOnBody(Category.top, a, box: box).angle,
        placementOnBody(Category.top, swapped, box: box).angle,
      );
    });

    test('a wild reading is held to a sensible lean', () {
      const wild = BodyPose(
        leftShoulder: Offset(0.52, 0.60),
        rightShoulder: Offset(0.48, 0.30),
        leftHip: Offset(0.56, 0.75),
        rightHip: Offset(0.44, 0.75),
      );
      expect(placementOnBody(Category.top, wild, box: box).angle, maxLean);
    });

    test('a top is offered the length of the torso', () {
      final p = placementOnBody(Category.top, body, box: box);
      expect(p.fitHeight, closeTo(0.25 * 1.27, 1e-9));
    });

    test('trousers are offered hips to ankles, when ankles show', () {
      final p = placementOnBody(Category.bottom, body, box: box);
      expect(p.fitHeight, closeTo(0.90 - p.top, 1e-9));
      const noFeet = BodyPose(
        leftShoulder: Offset(0.60, 0.30),
        rightShoulder: Offset(0.40, 0.30),
        leftHip: Offset(0.56, 0.55),
        rightHip: Offset(0.44, 0.55),
      );
      expect(placementOnBody(Category.bottom, noFeet, box: box).fitHeight, isNull);
    });

    test('a piece stretches a little to fit, never a lot', () {
      expect(fittedHeight(200, null), 200);
      expect(fittedHeight(200, 230), 230); // a slightly long torso
      expect(fittedHeight(200, 170), 170);
      // A skirt offered the length of a leg keeps its own length.
      expect(fittedHeight(200, 420), 200);
      expect(fittedHeight(200, 100), 200);
    });
  });

  group('steadying the tracked body', () {
    BodyPose at(double x) => BodyPose(
      leftShoulder: Offset(x + 0.1, 0.30),
      rightShoulder: Offset(x - 0.1, 0.30),
      leftHip: Offset(x + 0.06, 0.55),
      rightHip: Offset(x - 0.06, 0.55),
    );
    Duration ms(int n) => Duration(milliseconds: n);

    test('the first reading passes straight through', () {
      final s = PoseSmoother();
      expect(s.add(at(0.5), ms(0))!.leftShoulder.dx, closeTo(0.6, 1e-9));
    });

    test('jitter while standing still is damped', () {
      final s = PoseSmoother();
      var widest = 0.0;
      for (var i = 0; i < 40; i++) {
        // Flickers by half a percent of the frame either way.
        final out = s.add(at(0.5 + (i.isEven ? 0.005 : -0.005)), ms(i * 80))!;
        if (i > 10) {
          final off = (out.leftShoulder.dx - 0.6).abs();
          if (off > widest) widest = off;
        }
      }
      expect(widest, lessThan(0.0035));
    });

    test('a real step sideways is followed within a few frames', () {
      final s = PoseSmoother();
      for (var i = 0; i < 10; i++) {
        s.add(at(0.3), ms(i * 80));
      }
      BodyPose? out;
      for (var i = 10; i < 16; i++) {
        out = s.add(at(0.6), ms(i * 80));
      }
      // Six frames, about half a second, after a jump of 0.3.
      expect(out!.leftShoulder.dx, closeTo(0.7, 0.02));
    });

    test('losing the body forgets where it was', () {
      final s = PoseSmoother();
      s.add(at(0.2), ms(0));
      expect(s.add(null, ms(80)), isNull);
      expect(s.add(at(0.8), ms(160))!.leftShoulder.dx, closeTo(0.9, 1e-9));
    });

    test('ankles that drop out of frame come back unsmoothed', () {
      final s = PoseSmoother();
      BodyPose withAnkle(double? y) => BodyPose(
        leftShoulder: const Offset(0.6, 0.3),
        rightShoulder: const Offset(0.4, 0.3),
        leftHip: const Offset(0.56, 0.55),
        rightHip: const Offset(0.44, 0.55),
        leftAnkle: y == null ? null : Offset(0.55, y),
      );
      s.add(withAnkle(0.9), ms(0));
      expect(s.add(withAnkle(null), ms(80))!.leftAnkle, isNull);
      expect(s.add(withAnkle(0.7), ms(160))!.leftAnkle!.dy, closeTo(0.7, 1e-9));
    });
  });

  test('wearing a whole outfit replaces what was on', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final mirror = container.read(mirrorProvider.notifier);
    mirror.toggle(piece('d', Category.dress));
    mirror.wearAll([piece('t', Category.top), piece('b', Category.bottom)]);
    final wearing = container.read(mirrorProvider).wearing;
    expect(wearing.keys, {Category.top, Category.bottom});
    expect(container.read(mirrorProvider).isWearing('d'), isFalse);
  });
}
