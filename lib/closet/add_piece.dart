import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../theme/app_colors.dart';
import 'closet_item.dart';
import 'closet_state.dart';
import 'photo_drop.dart';
import 'photo_processing.dart';
import 'segmenter.dart';
import '../l10n/strings.dart';

/// One way of bringing a photo in from the source sheet.
enum _Source { camera, gallery, sample }

/// Photo source sheet, then the piece is cut out and hung up.
Future<void> startAddPiece(BuildContext context) async {
  // Start loading the cut-out model now, so it is ready by the time she
  // has chosen a photo.
  unawaited(warmUpSegmenter());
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
          if (canDropPhotos)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: Text(
                context.s.dropHint,
                style: Theme.of(context).textTheme.bodySmall,
              ),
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
    await addPieceFromBytes(context, bytes);
  } catch (e, stack) {
    debugPrint('Photo step failed: $e\n$stack');
    messenger.showSnackBar(SnackBar(content: Text(strings.photoUnreadable)));
  }
}

/// Sample photos offered when the app is being previewed on this
/// computer, so the closet can be tried without a camera or file picker.
/// Empty everywhere else.
Future<List<Uri>> samplePhotos() async {
  if (!kIsWeb) return const [];
  final host = Uri.base.host;
  if (host != 'localhost' && host != '127.0.0.1') return const [];
  try {
    final res = await http
        .get(Uri.base.resolve('photos/index.json'))
        .timeout(const Duration(seconds: 3));
    if (res.statusCode != 200) return const [];
    return [
      for (final name in jsonDecode(res.body) as List)
        Uri.base.resolve('photos/$name'),
    ];
  } catch (_) {
    return const [];
  }
}

/// Cuts the piece (or pieces) out of [bytes], works out what each one
/// is, and hangs it up. Used for picked, dropped, pasted and sample photos alike.
Future<void> addPieceFromBytes(BuildContext context, Uint8List bytes) async {
  final messenger = ScaffoldMessenger.of(context);
  final strings = context.s;
  final navigator = Navigator.of(context);
  var working = false;
  try {
    // Cutting a piece out takes a second or two; say so while it runs.
    working = true;
    unawaited(
      showDialog<void>(
        context: navigator.context,
        barrierDismissible: false,
        builder: (context) => PopScope(
          canPop: false,
          child: Dialog(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 16),
                  Flexible(child: Text(strings.cuttingOut)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final photo = await processPhoto(bytes, cutOut: true);
    navigator.pop();
    working = false;

    // A photo of several separate pieces goes in as separate items; two
    // alike (a pair of shoes) stay together. Nothing is asked: type,
    // warmth and dressiness are read off the photo, and any of them can
    // be changed later by tapping the piece.
    if (!navigator.mounted) return;
    final toAdd = photo.pieces.length > 1 && !photo.pair
        ? photo.pieces
        : [photo];
    final container = ProviderScope.containerOf(navigator.context);
    final added = [for (final p in toAdd) await savePiece(container, p)];
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          added.length == 1
              ? strings.hungUp(strings.pieceSummary(added.single))
              : strings.hungUpMany(added.length),
        ),
      ),
    );
  } catch (e, stack) {
    // Shown to her as a short message; logged in full for debugging.
    debugPrint('Photo step failed: $e\n$stack');
    if (working) navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text(strings.photoUnreadable)));
  }
}

/// A grid of sample photos to pick from.
class SampleSheet extends StatelessWidget {
  const SampleSheet({super.key, required this.samples});

  final List<Uri> samples;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.6,
        child: GridView.count(
          crossAxisCount: 3,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          children: [
            for (final uri in samples)
              GestureDetector(
                onTap: () => Navigator.pop(context, uri),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    uri.toString(),
                    fit: BoxFit.cover,
                    cacheWidth: 300,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Saves a processed photo as a closet item, using the cut-out when
/// there is one and the tags worked out from the photo. [category]
/// overrides the inferred type.
Future<ClosetItem> savePiece(
  ProviderContainer container,
  ProcessedPhoto photo, {
  Category? category,
}) async {
  final cut = photo.cutPng != null;
  final now = DateTime.now();
  final item = ClosetItem(
    id: now.microsecondsSinceEpoch.toString(),
    category: category ?? photo.tags.category,
    warmth: photo.tags.warmth,
    formality: photo.tags.formality,
    color: cut ? photo.cutColor ?? photo.color : photo.color,
    cutOut: cut,
    aspect: cut ? photo.cutAspect ?? photo.aspect : photo.aspect,
    createdAt: now,
  );
  await container
      .read(closetProvider.notifier)
      .add(item, cut ? photo.cutPng! : photo.png);
  return item;
}

/// The photo for one closet item, at thumbnail size.
class PiecePhoto extends ConsumerWidget {
  const PiecePhoto({
    super.key,
    required this.id,
    this.width,
    this.height,
    this.contain = false,
    this.alignment = Alignment.center,
  });

  /// Where a cut-out sits in its box: top for hanging, bottom for a shelf.
  final Alignment alignment;

  /// Cut-outs are shown whole; ordinary photos fill the frame.
  final bool contain;

  final String id;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Uint8List? bytes = ref.watch(closetPhotoProvider(id)).value;
    return ClipRRect(
      borderRadius: BorderRadius.circular(contain ? 0 : 8),
      child: bytes == null
          ? Container(
              width: width,
              height: height,
              color: context.colors.hairline,
            )
          : Image.memory(
              bytes,
              width: width,
              height: height,
              fit: contain ? BoxFit.contain : BoxFit.cover,
              alignment: contain ? alignment : Alignment.center,
              // Decode at thumbnail size so a full rail stays light on memory.
              cacheWidth: width == null ? null : (width! * 3).round(),
              gaplessPlayback: true,
            ),
    );
  }
}
