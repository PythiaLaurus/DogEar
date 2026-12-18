import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../platform/preferences_store.dart';
import '../domain/user_preferences_state.dart';

/// Loads and saves [UserPreferencesState] through a [PreferencesStore].
class PreferencesRepository {
  PreferencesRepository(this._store);

  static const String storageKey = 'settings.userPreferences';

  final PreferencesStore _store;

  /// Loads saved preferences, falling back to defaults on missing or corrupt
  /// data. Defaults are written back so later loads are clean.
  Future<UserPreferencesState> load() async {
    try {
      final json = await _store.readJson(storageKey);
      if (json != null) {
        return UserPreferencesState.fromJson(json);
      }
    } catch (error) {
      debugPrint('Failed to load preferences, using defaults: $error');
    }

    final defaults = UserPreferencesState.initialize();
    await save(defaults);
    return defaults;
  }

  Future<void> save(UserPreferencesState preferences) async {
    try {
      await _store.writeJson(storageKey, preferences.toJson());
    } catch (error) {
      debugPrint('Failed to save preferences: $error');
    }
  }
}

final preferencesRepositoryProvider = Provider<PreferencesRepository>(
  (ref) => PreferencesRepository(ref.watch(preferencesStoreProvider)),
);

/// Initial preferences loaded in `main.dart` before the first frame.
final initialPreferencesProvider = Provider<UserPreferencesState>(
  (ref) => throw UnimplementedError(
    'initialPreferencesProvider must be overridden in ProviderScope',
  ),
);
