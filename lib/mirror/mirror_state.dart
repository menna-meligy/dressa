import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../closet/closet_item.dart';
import '../closet/photo_processing.dart';

/// Something that can be tried on in the mirror: a piece from the closet,
/// or a piece photographed in a shop that she doesn't own yet.
@immutable
class MirrorPiece {
  MirrorPiece.fromCloset(ClosetItem item)
    : id = item.id,
      category = item.category,
      aspect = item.aspect,
      shopPhoto = null;

  MirrorPiece.fromShop({
    required this.id,
    required this.category,
    required ProcessedPhoto photo,
  }) : shopPhoto = photo,
       aspect = photo.cutPng != null
           ? photo.cutAspect ?? photo.aspect
           : photo.aspect;

  final String id;
  final Category category;

  /// The image's width divided by its height.
  final double aspect;

  /// Set for shop pieces, which live only in memory until she adds them
  /// to her closet.
  final ProcessedPhoto? shopPhoto;

  bool get isShop => shopPhoto != null;

  /// The image to draw for a shop piece: the cut-out if there is one.
  Uint8List? get shopImage => shopPhoto?.cutPng ?? shopPhoto?.png;
}

/// Her own nudge to a piece on top of where it is placed: a shift, in
/// fractions of the mirror, and a size factor.
@immutable
class Adjustment {
  const Adjustment({this.dx = 0, this.dy = 0, this.scale = 1});

  final double dx;
  final double dy;
  final double scale;
}

@immutable
class MirrorState {
  const MirrorState({
    this.wearing = const {},
    this.shopPieces = const [],
    this.adjustments = const {},
  });

  /// One piece per kind of clothing.
  final Map<Category, MirrorPiece> wearing;
  final List<MirrorPiece> shopPieces;
  final Map<Category, Adjustment> adjustments;

  bool isWearing(String id) => wearing.values.any((p) => p.id == id);
}

class MirrorNotifier extends Notifier<MirrorState> {
  @override
  MirrorState build() => const MirrorState();

  /// Puts a piece on, replacing whatever was in its place; tapping a
  /// piece that is already on takes it off. A dress replaces a top and
  /// bottom, and the reverse, because they can't be worn together.
  void toggle(MirrorPiece piece) {
    final wearing = {...state.wearing};
    final adjustments = {...state.adjustments}..remove(piece.category);

    if (wearing[piece.category]?.id == piece.id) {
      wearing.remove(piece.category);
    } else {
      wearing[piece.category] = piece;
      if (piece.category == Category.dress) {
        wearing
          ..remove(Category.top)
          ..remove(Category.bottom);
      } else if (piece.category == Category.top ||
          piece.category == Category.bottom) {
        wearing.remove(Category.dress);
      }
    }
    state = MirrorState(
      wearing: wearing,
      shopPieces: state.shopPieces,
      adjustments: adjustments,
    );
  }

  /// Adds a piece photographed in a shop and puts it on.
  void addShopPiece(MirrorPiece piece) {
    state = MirrorState(
      wearing: state.wearing,
      shopPieces: [piece, ...state.shopPieces],
      adjustments: state.adjustments,
    );
    toggle(piece);
  }

  void removeShopPiece(String id) {
    state = MirrorState(
      wearing: {
        for (final e in state.wearing.entries)
          if (e.value.id != id) e.key: e.value,
      },
      shopPieces: [
        for (final p in state.shopPieces)
          if (p.id != id) p,
      ],
      adjustments: state.adjustments,
    );
  }

  /// Moves and resizes the piece in [slot]. Size is kept between a third
  /// and three times the placed size so a piece can't be lost.
  void adjust(Category slot, {double dx = 0, double dy = 0, double scale = 1}) {
    final a = state.adjustments[slot] ?? const Adjustment();
    state = MirrorState(
      wearing: state.wearing,
      shopPieces: state.shopPieces,
      adjustments: {
        ...state.adjustments,
        slot: Adjustment(
          dx: a.dx + dx,
          dy: a.dy + dy,
          scale: (a.scale * scale).clamp(1 / 3, 3),
        ),
      },
    );
  }

  /// Puts a whole outfit on, replacing whatever was on. Used by "See it
  /// on me" on the Today tab.
  void wearAll(Iterable<MirrorPiece> pieces) {
    state = MirrorState(
      wearing: {for (final p in pieces) p.category: p},
      shopPieces: state.shopPieces,
    );
  }

  /// Takes everything off. Shop pieces stay in the tray.
  void clear() => state = MirrorState(shopPieces: state.shopPieces);

  /// Drops a closet piece that has been deleted.
  void forget(String id) {
    if (!state.isWearing(id)) return;
    state = MirrorState(
      wearing: {
        for (final e in state.wearing.entries)
          if (e.value.id != id) e.key: e.value,
      },
      shopPieces: state.shopPieces,
      adjustments: state.adjustments,
    );
  }
}

final mirrorProvider = NotifierProvider<MirrorNotifier, MirrorState>(
  MirrorNotifier.new,
);
