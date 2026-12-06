import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

abstract interface class ProfileStore {
  String? name();
  Future<void> saveName(String name);

  /// The chosen language code, or null to follow the phone.
  String? language();
  Future<void> saveLanguage(String? code);

  /// Small named settings, such as the morning reminder's time.
  String? setting(String key);
  Future<void> saveSetting(String key, String? value);
}

class HiveProfileStore implements ProfileStore {
  HiveProfileStore._(this._box);

  final Box<String> _box;

  /// Hive must already be initialised (the closet store does this).
  static Future<HiveProfileStore> open() async =>
      HiveProfileStore._(await Hive.openBox<String>('profile'));

  @override
  String? name() => _box.get('name');

  @override
  Future<void> saveName(String name) => _box.put('name', name);

  @override
  String? language() => _box.get('language');

  @override
  Future<void> saveLanguage(String? code) =>
      code == null ? _box.delete('language') : _box.put('language', code);

  @override
  String? setting(String key) => _box.get('setting:$key');

  @override
  Future<void> saveSetting(String key, String? value) => value == null
      ? _box.delete('setting:$key')
      : _box.put('setting:$key', value);
}

class MemoryProfileStore implements ProfileStore {
  MemoryProfileStore([this._name]);

  String? _name;

  @override
  String? name() => _name;

  @override
  Future<void> saveName(String name) async => _name = name;

  String? _language;

  @override
  String? language() => _language;

  @override
  Future<void> saveLanguage(String? code) async => _language = code;

  final _settings = <String, String>{};

  @override
  String? setting(String key) => _settings[key];

  @override
  Future<void> saveSetting(String key, String? value) async =>
      value == null ? _settings.remove(key) : _settings[key] = value;
}

final profileStoreProvider = Provider<ProfileStore>(
  (ref) => throw UnimplementedError('profileStoreProvider must be overridden'),
);

/// Her first name, or null until she has been through the welcome screen.
class ProfileNotifier extends Notifier<String?> {
  @override
  String? build() => ref.watch(profileStoreProvider).name();

  /// Saves a trimmed name. Blank names are ignored.
  Future<void> setName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    state = trimmed;
    await ref.read(profileStoreProvider).saveName(trimmed);
  }
}

final profileProvider = NotifierProvider<ProfileNotifier, String?>(
  ProfileNotifier.new,
);

/// The language she picked, or null to follow the phone's language.
class LanguageNotifier extends Notifier<String?> {
  @override
  String? build() => ref.watch(profileStoreProvider).language();

  Future<void> set(String? code) async {
    state = code;
    await ref.read(profileStoreProvider).saveLanguage(code);
  }
}

final languageProvider = NotifierProvider<LanguageNotifier, String?>(
  LanguageNotifier.new,
);
