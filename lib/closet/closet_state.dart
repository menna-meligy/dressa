import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../mirror/mirror_state.dart';
import 'closet_item.dart';
import 'closet_store.dart';

/// Supplied in main() once storage has opened, and by tests with a
/// [MemoryClosetStore].
final closetStoreProvider = Provider<ClosetStore>(
  (ref) => throw UnimplementedError('closetStoreProvider must be overridden'),
);

class ClosetNotifier extends Notifier<List<ClosetItem>> {
  @override
  List<ClosetItem> build() => ref.watch(closetStoreProvider).all();

  Future<void> add(ClosetItem item, Uint8List photo) async {
    await ref.read(closetStoreProvider).put(item, photo);
    state = [...state, item];
  }

  /// Changes a piece's tags. The photo and learned taste stay with it.
  Future<void> update(ClosetItem item) async {
    await ref.read(closetStoreProvider).update(item);
    state = [
      for (final i in state)
        if (i.id == item.id) item else i,
    ];
  }

  Future<void> remove(String id) async {
    await ref.read(closetStoreProvider).delete(id);
    state = [
      for (final i in state)
        if (i.id != id) i,
    ];
    ref.invalidate(closetPhotoProvider(id));
    // A deleted piece can't stay on the mirror.
    ref.read(mirrorProvider.notifier).forget(id);
  }
}

final closetProvider = NotifierProvider<ClosetNotifier, List<ClosetItem>>(
  ClosetNotifier.new,
);

/// One item's photo, read from storage the first time it is shown.
final closetPhotoProvider = FutureProvider.family<Uint8List?, String>(
  (ref, id) => ref.watch(closetStoreProvider).photo(id),
);
