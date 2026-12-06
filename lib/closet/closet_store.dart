import 'dart:convert';
import 'dart:typed_data';

import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import 'closet_item.dart';

/// Where closet items and their photos live. Everything stays on the
/// device; a synced implementation can be added behind this interface.
abstract interface class ClosetStore {
  List<ClosetItem> all();
  Future<void> put(ClosetItem item, Uint8List photo);

  /// Saves changed details for an item that already has a photo.
  Future<void> update(ClosetItem item);
  Future<void> delete(String id);
  Future<Uint8List?> photo(String id);
}

/// On-device storage. Item details sit in one box that is read at start;
/// photos sit in a lazy box, so each is only read when it is shown.
class HiveClosetStore implements ClosetStore {
  HiveClosetStore._(this._items, this._photos);

  final Box<String> _items;
  final LazyBox<Uint8List> _photos;

  static Future<HiveClosetStore> open() async {
    await Hive.initFlutter();
    return HiveClosetStore._(
      await Hive.openBox<String>('closet_items'),
      await Hive.openLazyBox<Uint8List>('closet_photos'),
    );
  }

  @override
  List<ClosetItem> all() =>
      _items.values
          .map(
            (s) => ClosetItem.fromJson(jsonDecode(s) as Map<String, Object?>),
          )
          .toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  @override
  Future<void> put(ClosetItem item, Uint8List photo) async {
    await _photos.put(item.id, photo);
    await _items.put(item.id, jsonEncode(item.toJson()));
  }

  @override
  Future<void> update(ClosetItem item) =>
      _items.put(item.id, jsonEncode(item.toJson()));

  @override
  Future<void> delete(String id) async {
    await _items.delete(id);
    await _photos.delete(id);
  }

  @override
  Future<Uint8List?> photo(String id) => _photos.get(id);
}

/// Keeps everything in memory. Used by tests.
class MemoryClosetStore implements ClosetStore {
  final _items = <String, ClosetItem>{};
  final _photos = <String, Uint8List>{};

  @override
  List<ClosetItem> all() => _items.values.toList();

  @override
  Future<void> put(ClosetItem item, Uint8List photo) async {
    _items[item.id] = item;
    _photos[item.id] = photo;
  }

  @override
  Future<void> update(ClosetItem item) async => _items[item.id] = item;

  @override
  Future<void> delete(String id) async {
    _items.remove(id);
    _photos.remove(id);
  }

  @override
  Future<Uint8List?> photo(String id) async => _photos[id];
}
