import 'package:flutter/material.dart';

import '../closet/add_piece.dart';
import '../closet/closet_item.dart';

/// Lays an outfit out the way it would be worn: top over bottom down the
/// middle (or a dress), the outer layer to one side, bag and shoes to
/// the other. Each piece keeps its own proportions.
class OutfitLayout extends StatelessWidget {
  const OutfitLayout({super.key, required this.pieces, this.height = 300});

  final List<ClosetItem> pieces;
  final double height;

  @override
  Widget build(BuildContext context) {
    ClosetItem? of(Category c) =>
        pieces.where((p) => p.category == c).firstOrNull;
    final top = of(Category.top), bottom = of(Category.bottom);
    final dress = of(Category.dress), outer = of(Category.outerwear);
    final shoes = of(Category.shoes), bag = of(Category.bag);
    final hasSides = outer != null || bag != null || shoes != null;

    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth, h = height;

        /// A piece [tall] high (a fraction of the layout), centred on
        /// [cx] with its top at [y], never wider than [maxWide].
        Widget place(
          ClosetItem item, {
          required double cx,
          required double y,
          required double tall,
          required double maxWide,
        }) {
          var ph = tall * h, pw = ph * item.aspect;
          if (pw > maxWide * w) {
            pw = maxWide * w;
            ph = pw / item.aspect;
          }
          return PositionedDirectional(
            start: cx * w - pw / 2,
            top: y * h,
            width: pw,
            height: ph,
            child: PiecePhoto(
              id: item.id,
              width: pw,
              height: ph,
              contain: item.cutOut,
              alignment: Alignment.topCenter,
            ),
          );
        }

        // With nothing at the sides, the body sits in the middle.
        final body = hasSides ? 0.46 : 0.5;
        return SizedBox(
          height: h,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (outer != null)
                place(outer, cx: 0.15, y: 0.04, tall: 0.5, maxWide: 0.28),
              if (bottom != null)
                place(bottom, cx: body, y: 0.40, tall: 0.58, maxWide: 0.4),
              if (dress != null)
                place(dress, cx: body, y: 0.03, tall: 0.92, maxWide: 0.46),
              // Drawn after the bottom, so a top's hem sits over a waistband.
              if (top != null)
                place(top, cx: body, y: 0.02, tall: 0.44, maxWide: 0.44),
              if (bag != null)
                place(bag, cx: 0.85, y: 0.12, tall: 0.3, maxWide: 0.26),
              if (shoes != null)
                place(shoes, cx: 0.84, y: 0.66, tall: 0.26, maxWide: 0.3),
            ],
          ),
        );
      },
    );
  }
}
