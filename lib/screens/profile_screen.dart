import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../closet/photo_processing.dart';
import '../engine/style_profile.dart';
import '../state/check_in.dart';
import '../state/inspiration_state.dart';
import '../state/profile_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'cycle_section.dart';
import 'morning_section.dart';
import 'theme_gallery.dart';
import '../l10n/strings.dart';

/// Her style: up to three photos of outfits she loves, and a few words
/// for her taste. Both give the first suggestions a head start.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _addPhoto(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final unreadable = context.s.photoUnreadable;
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 90,
      );
      if (file == null) return;
      final photo = await processPhoto(await file.readAsBytes());
      await ref
          .read(inspirationProvider.notifier)
          .add(
            Inspiration(
              id: DateTime.now().microsecondsSinceEpoch.toString(),
              palette: photo.palette,
            ),
            photo.png,
          );
    } catch (e, stack) {
      // Shown to her as a short message; logged in full for debugging.
      debugPrint('Photo step failed: $e\n$stack');
      messenger.showSnackBar(SnackBar(content: Text(unreadable)));
    }
  }

  Future<void> _rename(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController(text: ref.read(profileProvider));
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.s.yourName),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.s.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(context.s.save),
          ),
        ],
      ),
    );
    if (name != null) await ref.read(profileProvider.notifier).setName(name);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final c = context.colors;
    final state = ref.watch(inspirationProvider);
    final notifier = ref.read(inspirationProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(context.s.yourStyle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppMetrics.gutter),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    ref.watch(profileProvider) ?? '',
                    style: t.headlineMedium,
                  ),
                ),
                TextButton(
                  onPressed: () => _rename(context, ref),
                  child: Text(context.s.changeName),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(child: Text(context.s.language, style: t.titleSmall)),
                for (final (code, label) in const [
                  ('en', 'English'),
                  ('ar', 'العربية'),
                ])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8),
                    child: ChoiceChip(
                      label: Text(label),
                      selected:
                          Localizations.localeOf(context).languageCode == code,
                      onSelected: (_) =>
                          ref.read(languageProvider.notifier).set(code),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 28),
            Text(context.s.outfitsYouLove, style: t.headlineSmall),
            const SizedBox(height: 6),
            Text(context.s.outfitsYouLoveBody, style: t.bodyMedium),
            const SizedBox(height: 16),
            Row(
              children: [
                for (var i = 0; i < maxInspirations; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 3 / 4,
                      child: i < state.photos.length
                          ? _Photo(
                              inspiration: state.photos[i],
                              onRemove: () =>
                                  notifier.remove(state.photos[i].id),
                            )
                          : _AddSlot(
                              enabled: i == state.photos.length,
                              onTap: () => _addPhoto(context, ref),
                            ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 32),
            Text(context.s.wordsForStyle, style: t.headlineSmall),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in StyleTag.values)
                  // ChoiceChip, because the theme gives its selected label a light
                  // colour; FilterChip keeps the dark one.
                  ChoiceChip(
                    label: Text(context.s.styleTag(tag)),
                    selected: state.tags.contains(tag),
                    onSelected: (_) => notifier.toggleTag(tag),
                  ),
              ],
            ),
            const SizedBox(height: 32),
            const MorningSection(),
            const SizedBox(height: 32),
            const CycleSection(),
            const SizedBox(height: 32),
            // A developer page; left out of the app she installs.
            if (kDebugMode) ...[
              Divider(color: c.hairline),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => Consumer(
                      builder: (context, ref, _) => ThemeGallery(
                        mood: ref.watch(checkInProvider).mood,
                        onMood: ref.read(checkInProvider.notifier).setMood,
                      ),
                    ),
                  ),
                ),
                child: Text(context.s.styleGuide),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Photo extends ConsumerWidget {
  const _Photo({required this.inspiration, required this.onRemove});

  final Inspiration inspiration;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final bytes = ref.watch(inspirationPhotoProvider(inspiration.id)).value;
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: bytes == null
              ? ColoredBox(color: c.hairline)
              : Image.memory(bytes, fit: BoxFit.cover, cacheWidth: 360),
        ),
        // The colours taken from this photo.
        PositionedDirectional(
          start: 8,
          bottom: 8,
          child: Row(
            children: [
              for (final colour in inspiration.palette)
                Container(
                  width: 12,
                  height: 12,
                  margin: const EdgeInsetsDirectional.only(end: 4),
                  decoration: BoxDecoration(
                    color: Color(colour),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white),
                  ),
                ),
            ],
          ),
        ),
        PositionedDirectional(
          end: 0,
          top: 0,
          child: IconButton(
            onPressed: onRemove,
            tooltip: context.s.removePhoto,
            icon: const Icon(Icons.close, size: 18),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: c.ink,
              minimumSize: const Size(28, 28),
              padding: EdgeInsets.zero,
            ),
          ),
        ),
      ],
    );
  }
}

class _AddSlot extends StatelessWidget {
  const _AddSlot({required this.enabled, required this.onTap});

  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: enabled,
      label: context.s.addPhoto,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: enabled ? c.metal : c.hairline),
          ),
          child: Icon(Icons.add, color: enabled ? c.inkSoft : c.hairline),
        ),
      ),
    );
  }
}
