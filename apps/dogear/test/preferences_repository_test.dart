import 'package:dogear/features/settings/data/preferences_repository.dart';
import 'package:dogear/features/settings/domain/auto_pin_app.dart';
import 'package:dogear/features/settings/domain/user_preferences_state.dart';
import 'package:dogear/l10n/app_language.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

import 'support/fakes.dart';

void main() {
  group('UserPreferencesState JSON', () {
    test('round-trips all fields', () {
      final prefs = UserPreferencesState.initialize().copyWith(
        dogEarColorArgb: 0xFF112233,
        dogEarSize: 30,
        closeToTray: false,
        showTrayIcon: false,
        autostart: true,
        themeMode: ThemeMode.dark,
        language: AppLanguage.zh,
        autoPinApps: const [
          AutoPinApp(
            displayName: 'Notes',
            executablePath: r'C:\Apps\Notes.exe',
          ),
        ],
      );

      final restored = UserPreferencesState.fromJson(prefs.toJson());

      expect(restored.dogEarColorArgb, 0xFF112233);
      expect(restored.dogEarSize, 30);
      expect(restored.closeToTray, isFalse);
      expect(restored.showTrayIcon, isFalse);
      expect(restored.autostart, isTrue);
      expect(restored.themeMode, ThemeMode.dark);
      expect(restored.language, AppLanguage.zh);
      expect(restored.autoPinApps, hasLength(1));
      expect(restored.autoPinApps.single.displayName, 'Notes');
      expect(restored.autoPinApps.single.executablePath, r'C:\Apps\Notes.exe');
      expect(restored.shortcut?.key, UserPrefsDefaults.shortcutDefault.key);
      expect(
        restored.shortcut?.modifiers,
        UserPrefsDefaults.shortcutDefault.modifiers,
      );
    });

    test(
      'legacy JSON without new fields defaults to system language and no auto-pin apps',
      () {
        final json = UserPreferencesState.initialize().toJson()
          ..remove('themeMode')
          ..remove('language')
          ..remove('dogEarSize')
          ..remove('autoPinApps');

        final restored = UserPreferencesState.fromJson(json);

        expect(restored.themeMode, ThemeMode.system);
        expect(restored.language, AppLanguage.system);
        expect(restored.dogEarSize, UserPrefsDefaults.dogEarSizeDefault);
        expect(restored.autoPinApps, isEmpty);
      },
    );
  });

  group('PreferencesRepository', () {
    const key = PreferencesRepository.storageKey;

    test(
      'load returns defaults when nothing is saved and persists them',
      () async {
        final store = FakePreferencesStore();
        final repository = PreferencesRepository(store);

        final prefs = await repository.load();

        expect(prefs.closeToTray, UserPrefsDefaults.closeToTrayDefault);
        expect(prefs.themeMode, ThemeMode.system);
        expect(store.data[key], isNotNull);
        expect(store.data[key]!['themeMode'], 'system');
      },
    );

    test('load returns saved preferences', () async {
      final store = FakePreferencesStore();
      final repository = PreferencesRepository(store);
      final saved = UserPreferencesState.initialize().copyWith(
        dogEarColorArgb: 0xFF010203,
        themeMode: ThemeMode.light,
      );
      await repository.save(saved);

      final loaded = await repository.load();

      expect(loaded.dogEarColorArgb, 0xFF010203);
      expect(loaded.themeMode, ThemeMode.light);
    });

    test('load falls back to defaults on corrupt data', () async {
      final store = FakePreferencesStore();
      store.data[key] = {'dogEarColorArgb': 'not-a-number'};
      final repository = PreferencesRepository(store);

      final loaded = await repository.load();

      expect(loaded.dogEarColorArgb, UserPrefsDefaults.dogEarColorArgbDefault);
      expect(store.data[key]!['dogEarColorArgb'], isA<int>());
    });

    test('save swallows storage failures', () async {
      final store = FakePreferencesStore()..failWrites = true;
      final repository = PreferencesRepository(store);

      await expectLater(
        repository.save(UserPreferencesState.initialize()),
        completes,
      );
    });
  });
}
