import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../closet/add_piece.dart';
import '../closet/closet_item.dart';
import '../closet/closet_state.dart';
import '../closet/photo_processing.dart';
import '../engine/shop_check.dart';
import '../engine/wishlist.dart';
import '../l10n/strings.dart';
import '../mirror/mirror_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Shopping with intention: check a piece she is holding in a shop
/// against her closet, and see the few pieces her closet is missing.
class ShopScreen extends ConsumerWidget {
  const ShopScreen({super.key, this.onTryOn});

  /// Opens the Mirror, after a shop piece has been put on there.
  final VoidCallback? onTryOn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    final closet = ref.watch(closetProvider);
    final gaps = findGaps(closet);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppMetrics.gutter),
        children: [
          // In a shop: the question she has right now.
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: c.tint,
              borderRadius: BorderRadius.circular(AppMetrics.cardRadius),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.s.checkPiece, style: t.headlineMedium),
                const SizedBox(height: 6),
                Text(
                  context.s.checkPieceBody,
                  style: t.bodyMedium!.copyWith(color: c.ink),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => startShopCheck(context, onTryOn: onTryOn),
                  icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                  label: Text(context.s.shopPhotoLabel),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Text(context.s.worthBuying, style: t.headlineLarge),
          const SizedBox(height: 8),
          Text(
            closet.isEmpty
                ? context.s.shopIntentionBody
                : gaps.isEmpty
                ? context.s.nothingStandsOut
                : context.s.basedOnOwn,
            style: t.bodyMedium,
          ),
          const SizedBox(height: 20),
          for (final g in gaps) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.s.gapTitle(g), style: t.headlineSmall),
                    const SizedBox(height: 6),
                    Text(context.s.gapReason(g), style: t.bodyMedium),
                    if (g.unlocks > 0) ...[
                      const SizedBox(height: 10),
                      Text(
                        context.s.newOutfits(g.unlocks),
                        style: t.labelMedium!.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (gaps.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                context.s.buyFromList,
                style: t.bodySmall!.copyWith(color: c.inkFaint),
              ),
            ),
        ],
      ),
    );
  }
}

enum _Source { camera, gallery, sample }

/// Photographs a piece in a shop, then shows what her closet says about
/// buying it.
Future<void> startShopCheck(
  BuildContext context, {
  VoidCallback? onTryOn,
}) async {
  final samples = await samplePhotos();
  if (!context.mounted) return;
  final source = await showModalBottomSheet<_Source>(
    context: context,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined),
            title: Text(context.s.takePhoto),
            onTap: () => Navigator.pop(context, _Source.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(context.s.choosePhotos),
            onTap: () => Navigator.pop(context, _Source.gallery),
          ),
          if (samples.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.collections_outlined),
              title: Text(context.s.useSample),
              onTap: () => Navigator.pop(context, _Source.sample),
            ),
          const SizedBox(height: 12),
        ],
      ),
    ),
  );
  if (source == null || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  final strings = context.s;
  try {
    final Uint8List? bytes;
    if (source == _Source.sample) {
      final uri = await showModalBottomSheet<Uri>(
        context: context,
        isScrollControlled: true,
        builder: (context) => SampleSheet(samples: samples),
      );
      bytes = uri == null ? null : (await http.get(uri)).bodyBytes;
    } else {
      final file = await ImagePicker().pickImage(
        source: source == _Source.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 90,
      );
      bytes = await file?.readAsBytes();
    }
    if (bytes == null || !context.mounted) return;
    final photo = await processPhoto(bytes, cutOut: true);
    if (!context.mounted) return;
    await showShopCheck(context, photo, onTryOn: onTryOn);
  } catch (e, stack) {
    debugPrint('Photo step failed: $e\n$stack');
    messenger.showSnackBar(SnackBar(content: Text(strings.photoUnreadable)));
  }
}

/// The piece as the app read it off the photo, as it would sit in the
/// closet. Its tags can be corrected on the sheet.
ClosetItem candidateFrom(ProcessedPhoto photo) {
  final cut = photo.cutPng != null;
  return ClosetItem(
    id: 'shop-${DateTime.now().microsecondsSinceEpoch}',
    category: photo.tags.category,
    warmth: photo.tags.warmth,
    formality: photo.tags.formality,
    color: cut ? photo.cutColor ?? photo.color : photo.color,
    cutOut: cut,
    aspect: cut ? photo.cutAspect ?? photo.aspect : photo.aspect,
    createdAt: DateTime.now(),
  );
}

/// The verdict sheet for one photographed piece.
Future<void> showShopCheck(
  BuildContext context,
  ProcessedPhoto photo, {
  VoidCallback? onTryOn,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (context) => _CheckSheet(photo: photo, onTryOn: onTryOn),
);

class _CheckSheet extends ConsumerStatefulWidget {
  const _CheckSheet({required this.photo, this.onTryOn});

  final ProcessedPhoto photo;
  final VoidCallback? onTryOn;

  @override
  ConsumerState<_CheckSheet> createState() => _CheckSheetState();
}

class _CheckSheetState extends ConsumerState<_CheckSheet> {
  late ClosetItem _piece = candidateFrom(widget.photo);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    final closet = ref.watch(closetProvider);
    final check = checkPiece(_piece, closet);
    final photo = widget.photo;
    final colour = switch (check.verdict) {
      Verdict.buy => const Color(0xFF2F6B47),
      Verdict.maybe => c.inkSoft,
      Verdict.skip => Theme.of(context).colorScheme.error,
    };

    Widget row(String title, List<ClosetItem> items) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        Text(title, style: t.labelMedium!.copyWith(color: c.inkFaint)),
        const SizedBox(height: 8),
        SizedBox(
          height: 84,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, i) => Semantics(
              label: context.s.pieceSummary(items[i]),
              child: PiecePhoto(
                id: items[i].id,
                width: 64,
                height: 84,
                contain: items[i].cutOut,
              ),
            ),
          ),
        ),
      ],
    );

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      photo.cutPng ?? photo.png,
                      width: 96,
                      height: 128,
                      fit: photo.cutPng != null
                          ? BoxFit.contain
                          : BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.s.verdict(check.verdict),
                          style: t.headlineLarge!.copyWith(color: colour),
                        ),
                        const SizedBox(height: 8),
                        for (final line in context.s.verdictReasons(
                          check,
                          _piece,
                        ))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(line, style: t.bodyMedium),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // What it is was read off the photo; correct it here.
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final v in Category.values)
                    ChoiceChip(
                      label: Text(context.s.category(v)),
                      selected: v == _piece.category,
                      onSelected: (_) =>
                          setState(() => _piece = _piece.copyWith(category: v)),
                    ),
                ],
              ),
              if (check.goesWith.isNotEmpty)
                row(context.s.goesWithTitle, check.goesWith),
              if (check.similar.isNotEmpty)
                row(context.s.similarTitle, check.similar),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        ref
                            .read(mirrorProvider.notifier)
                            .addShopPiece(
                              MirrorPiece.fromShop(
                                id: _piece.id,
                                category: _piece.category,
                                photo: photo,
                              ),
                            );
                        Navigator.pop(context);
                        widget.onTryOn?.call();
                      },
                      child: Text(context.s.tryItOn),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        final navigator = Navigator.of(context);
                        await savePiece(
                          ProviderScope.containerOf(context),
                          photo,
                          category: _piece.category,
                        );
                        navigator.pop();
                      },
                      child: Text(context.s.iBoughtIt),
                    ),
                  ),
                ],
              ),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(context.s.notBuying),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
