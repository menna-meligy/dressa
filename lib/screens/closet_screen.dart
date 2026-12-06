import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../closet/add_piece.dart';
import '../closet/closet_item.dart';
import '../closet/closet_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/hanger.dart';
import '../l10n/strings.dart';

typedef _Section = ({
  String Function(S) title,
  Set<Category> categories,
  bool hanging,
});

final List<_Section> _sections = [
  (
    title: (s) => s.secTops,
    categories: {Category.top, Category.dress},
    hanging: true,
  ),
  (title: (s) => s.secOuter, categories: {Category.outerwear}, hanging: true),
  (title: (s) => s.secBottoms, categories: {Category.bottom}, hanging: true),
  (
    title: (s) => s.secShoesBags,
    categories: {Category.shoes, Category.bag, Category.accessory},
    hanging: false,
  ),
];

/// The wardrobe: one rail per kind of clothing, a shelf for shoes and
/// bags. Empty hangers mark where pieces will go.
class ClosetScreen extends ConsumerWidget {
  const ClosetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    final items = ref.watch(closetProvider);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: AppMetrics.gutter),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppMetrics.gutter,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(context.s.yourWardrobe, style: t.headlineLarge),
                    Text(context.s.pieces(items.length), style: t.bodySmall),
                  ],
                ),
                if (items.isEmpty) ...[
                  const SizedBox(height: 8),
                  Text(context.s.closetEmptyHint, style: t.bodyMedium),
                ],
              ],
            ),
          ),
          const SizedBox(height: 28),
          for (final s in _sections) ...[
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppMetrics.gutter,
              ),
              child: Text(
                s.title(context.s),
                style: t.labelMedium!.copyWith(color: c.inkFaint),
              ),
            ),
            const SizedBox(height: 10),
            _Rail(
              items: [
                for (final i in items)
                  if (s.categories.contains(i.category)) i,
              ],
              hanging: s.hanging,
            ),
            const SizedBox(height: 28),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppMetrics.gutter,
            ),
            child: OutlinedButton.icon(
              onPressed: () => startAddPiece(context),
              icon: const Icon(Icons.add, size: 18),
              label: Text(context.s.addPiece),
            ),
          ),
        ],
      ),
    );
  }
}

const _minPieceWidth = 56.0;
const _maxPieceWidth = 170.0;
const _pieceHeight = 132.0;
const _shelfHeight = 92.0;
const _hangerHeight = 26.0;

/// How far a cut-out garment is drawn up over its hanger, so the
/// shoulders hide the hanger's arms and only the hook shows.
const _drape = 13.0;

/// A horizontally scrolling rail (or shelf). Built lazily, so a rail of
/// two hundred pieces only builds the handful on screen.
class _Rail extends StatelessWidget {
  const _Rail({required this.items, required this.hanging});

  final List<ClosetItem> items;
  final bool hanging;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const pad = EdgeInsets.symmetric(horizontal: AppMetrics.gutter);

    if (items.isEmpty) {
      return Padding(
        padding: pad,
        child: hanging
            ? const EmptyRail(hangers: 4)
            : Padding(
                padding: const EdgeInsets.only(top: 34),
                child: Container(height: 2, color: c.hairline),
              ),
      );
    }

    final height = hanging ? _hangerHeight + _pieceHeight : _shelfHeight + 6;
    return SizedBox(
      height: height,
      child: Stack(
        children: [
          // The rail runs along the top; the shelf along the bottom.
          Positioned(
            left: AppMetrics.gutter,
            right: AppMetrics.gutter,
            top: hanging ? 6 : null,
            bottom: hanging ? null : 0,
            child: Container(height: 2, color: hanging ? c.metal : c.hairline),
          ),
          ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: pad,
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (context, i) =>
                _Piece(item: items[i], hanging: hanging),
          ),
        ],
      ),
    );
  }
}

class _Piece extends StatelessWidget {
  const _Piece({required this.item, required this.hanging});

  final ClosetItem item;
  final bool hanging;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: context.s.pieceSummary(item),
      child: GestureDetector(
        onTap: () => _showPiece(context, item),
        child: hanging ? _hung(context) : _shelved(),
      ),
    );
  }

  /// A hanging piece is as tall as the rail allows, unless that would
  /// make it too wide, in which case it is as wide as allowed. Tall
  /// trousers and a wide coat then read at a similar scale.
  Widget _hung(BuildContext context) {
    final drape = item.cutOut ? _drape : 0.0;
    var h = _pieceHeight - 4 + drape, w = h * item.aspect;
    if (w > _maxPieceWidth) {
      w = _maxPieceWidth;
      h = w / item.aspect;
    }
    if (w < _minPieceWidth) w = _minPieceWidth;
    return SizedBox(
      width: w,
      height: _hangerHeight + _pieceHeight,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          // The hook reaches up to the rail.
          Positioned(
            top: 4,
            child: CustomPaint(
              size: const Size(52, _hangerHeight - 4),
              painter: HangerPainter(color: context.colors.metal),
            ),
          ),
          // A cut-out drapes over the hanger; a plain photo hangs just
          // below it.
          Positioned(
            top: _hangerHeight - drape,
            child: PiecePhoto(
              id: item.id,
              width: w,
              height: h,
              contain: item.cutOut,
              alignment: Alignment.topCenter,
            ),
          ),
        ],
      ),
    );
  }

  /// Shoes and bags stand on the shelf.
  Widget _shelved() {
    var h = _shelfHeight, w = h * item.aspect;
    if (w > _maxPieceWidth) {
      w = _maxPieceWidth;
      h = w / item.aspect;
    }
    return SizedBox(
      width: w,
      height: _shelfHeight,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: PiecePhoto(
          id: item.id,
          width: w,
          height: h,
          contain: item.cutOut,
          alignment: Alignment.bottomCenter,
        ),
      ),
    );
  }
}

void _showPiece(BuildContext context, ClosetItem original) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => Consumer(
      builder: (context, ref, _) {
        final t = Theme.of(context).textTheme;
        // Read the live item, so the chips reflect each edit at once.
        final item = ref
            .watch(closetProvider)
            .where((i) => i.id == original.id)
            .firstOrNull;
        if (item == null) return const SizedBox.shrink();
        final closet = ref.read(closetProvider.notifier);

        Widget chips<T>(
          List<T> values,
          T selected,
          String Function(T) label,
          ClosetItem Function(T) change, {
          bool none = false,
        }) => Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final v in values)
                ChoiceChip(
                  label: Text(label(v)),
                  selected: !none && v == selected,
                  onSelected: (_) => closet.update(change(v)),
                ),
            ],
          ),
        );

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PiecePhoto(
                  id: item.id,
                  width: 150,
                  height: 190,
                  contain: item.cutOut,
                ),
                const SizedBox(height: 12),
                Text(
                  context.s.category(item.category),
                  style: t.headlineMedium,
                ),
                chips(
                  Category.values,
                  item.category,
                  (v) => context.s.category(v),
                  (v) => item.copyWith(category: v),
                ),
                chips(
                  Warmth.values,
                  item.warmth,
                  (v) => context.s.warmth(v),
                  (v) => item.copyWith(warmth: v),
                ),
                chips(
                  Formality.values,
                  item.formality,
                  (v) => context.s.formality(v),
                  (v) => item.copyWith(formality: v),
                ),
                // Only clothes can cover up; shoes and bags aren't asked.
                if (item.category != Category.shoes &&
                    item.category != Category.bag &&
                    item.category != Category.accessory) ...[
                  const SizedBox(height: 16),
                  Text(context.s.coverageQ, style: t.bodySmall),
                  chips<Coverage>(
                    Coverage.values,
                    // No answer yet shows neither chip selected.
                    item.coverage ?? Coverage.values.first,
                    (v) => context.s.coverage(v),
                    (v) => item.copyWith(coverage: v),
                    none: item.coverage == null,
                  ),
                ],
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () {
                    closet.remove(item.id);
                    Navigator.pop(context);
                  },
                  child: Text(context.s.removeFromCloset),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
