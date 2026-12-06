import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../engine/style_profile.dart';

/// A photo of an outfit she loves, kept for its colours.
@immutable
class Inspiration {
  const Inspiration({required this.id, required this.palette});

  final String id;

  /// Main colours, as 0xAARRGGBB.
  final List<int> palette;
}

const maxInspirations = 3;

abstract interface class InspirationStore {
  List<Inspiration> all();
  Future<void> put(Inspiration inspiration, Uint8List photo);
  Future<void> delete(String id);
  Future<Uint8List?> photo(String id);
  Set<StyleTag> tags();
  Future<void> saveTags(Set<StyleTag> tags);
}

class HiveInspirationStore implements InspirationStore {
  HiveInspirationStore._(this._meta, this._photos);

  final Box<String> _meta;
  final LazyBox<Uint8List> _photos;

  /// Hive must already be initialised (the closet store does this).
  static Future<HiveInspirationStore> open() async => HiveInspirationStore._(
    await Hive.openBox<String>('inspiration'),
    await Hive.openLazyBox<Uint8List>('inspiration_photos'),
  );

  @override
  List<Inspiration> all() => [
    for (final key in _meta.keys.cast<String>().toList()..sort())
      if (key.startsWith('photo:'))
        Inspiration(
          id: key.substring(6),
          palette: (jsonDecode(_meta.get(key)!) as List).cast<int>(),
        ),
  ];

  @override
  Future<void> put(Inspiration inspiration, Uint8List photo) async {
    await _photos.put(inspiration.id, photo);
    await _meta.put('photo:${inspiration.id}', jsonEncode(inspiration.palette));
  }

  @override
  Future<void> delete(String id) async {
    await _meta.delete('photo:$id');
    await _photos.delete(id);
  }

  @override
  Future<Uint8List?> photo(String id) => _photos.get(id);

  @override
  Set<StyleTag> tags() => {
    for (final name in (jsonDecode(_meta.get('tags') ?? '[]') as List))
      StyleTag.values.byName(name as String),
  };

  @override
  Future<void> saveTags(Set<StyleTag> tags) =>
      _meta.put('tags', jsonEncode([for (final t in tags) t.name]));
}

class MemoryInspirationStore implements InspirationStore {
  final _items = <String, Inspiration>{};
  final _photos = <String, Uint8List>{};
  Set<StyleTag> _tags = {};

  @override
  List<Inspiration> all() => _items.values.toList();

  @override
  Future<void> put(Inspiration inspiration, Uint8List photo) async {
    _items[inspiration.id] = inspiration;
    _photos[inspiration.id] = photo;
  }

  @override
  Future<void> delete(String id) async {
    _items.remove(id);
    _photos.remove(id);
  }

  @override
  Future<Uint8List?> photo(String id) async => _photos[id];

  @override
  Set<StyleTag> tags() => _tags;

  @override
  Future<void> saveTags(Set<StyleTag> tags) async => _tags = tags;
}

final inspirationStoreProvider = Provider<InspirationStore>(
  (ref) =>
      throw UnimplementedError('inspirationStoreProvider must be overridden'),
);

@immutable
class InspirationState {
  const InspirationState({required this.photos, required this.tags});

  final List<Inspiration> photos;
  final Set<StyleTag> tags;

  bool get full => photos.length >= maxInspirations;

  /// The starting taste these photos and tags add up to.
  Map<String, double> get seed =>
      seedWeights([for (final p in photos) p.palette], tags);
}

class InspirationNotifier extends Notifier<InspirationState> {
  @override
  InspirationState build() {
    final store = ref.watch(inspirationStoreProvider);
    return InspirationState(photos: store.all(), tags: store.tags());
  }

  /// Adds a photo. Does nothing once there are [maxInspirations].
  Future<void> add(Inspiration inspiration, Uint8List photo) async {
    if (state.full) return;
    await ref.read(inspirationStoreProvider).put(inspiration, photo);
    state = InspirationState(
      photos: [...state.photos, inspiration],
      tags: state.tags,
    );
  }

  Future<void> remove(String id) async {
    await ref.read(inspirationStoreProvider).delete(id);
    state = InspirationState(
      photos: [
        for (final p in state.photos)
          if (p.id != id) p,
      ],
      tags: state.tags,
    );
    ref.invalidate(inspirationPhotoProvider(id));
  }

  Future<void> toggleTag(StyleTag tag) async {
    final tags = {...state.tags};
    if (!tags.remove(tag)) tags.add(tag);
    state = InspirationState(photos: state.photos, tags: tags);
    await ref.read(inspirationStoreProvider).saveTags(tags);
  }
}

final inspirationProvider =
    NotifierProvider<InspirationNotifier, InspirationState>(
      InspirationNotifier.new,
    );

final inspirationPhotoProvider = FutureProvider.family<Uint8List?, String>(
  (ref, id) => ref.watch(inspirationStoreProvider).photo(id),
);
