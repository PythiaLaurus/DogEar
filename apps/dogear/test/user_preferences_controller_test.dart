import 'dart:ui' show Color;

import 'package:dogear/features/settings/application/user_preferences.dart';
import 'package:dogear/features/settings/data/preferences_repository.dart';
import 'package:dogear/features/window_pinning/application/window_pinning_controller.dart';
import 'package:dogear/l10n/app_language.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:hotkey_manager/hotkey_manager.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

import 'support/fakes.dart';

HotKey _hotKey(LogicalKeyboardKey key) => HotKey(
  key: key,
  modifiers: const [HotKeyModifier.control],
  scope: HotKeyScope.system,
);

void main() {
  const storageKey = PreferencesRepository.storageKey;

  test('build starts from preloaded preferences', () {
    final custom = UserPreferencesState.initialize().copyWith(
      themeMode: ThemeMode.dark,
      dogEarColorArgb: 0xFF000000,
    );
    final harness = TestHarness(initial: custom);
    addTearDown(harness.dispose);

    final state = harness.container.read(userPreferencesControllerProvider);

    expect(state.themeMode, ThemeMode.dark);
    expect(state.dogEarColorArgb, 0xFF000000);
  });

  test('updateThemeMode updates state and persists', () async {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    final controller = harness.container.read(
      userPreferencesControllerProvider.notifier,
    );

    await controller.updateThemeMode(ThemeMode.dark);

    expect(
      harness.container.read(userPreferencesControllerProvider).themeMode,
      ThemeMode.dark,
    );
    expect(harness.store.data[storageKey]!['themeMode'], 'dark');
  });

  test('updateDogEarColor applies overlay color and persists', () async {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    final controller = harness.container.read(
      userPreferencesControllerProvider.notifier,
    );

    await controller.updateDogEarColor(0xFF00FF00);

    expect(harness.overlay.colors.last, const Color(0xFF00FF00));
    expect(
      harness.container.read(userPreferencesControllerProvider).dogEarColorArgb,
      0xFF00FF00,
    );
    expect(harness.store.data[storageKey]!['dogEarColorArgb'], 0xFF00FF00);
  });

  test(
    'color preview updates state without saving and cancel restores it',
    () async {
      final harness = TestHarness();
      addTearDown(harness.dispose);
      final controller = harness.container.read(
        userPreferencesControllerProvider.notifier,
      );
      const original = UserPrefsDefaults.dogEarColorArgbDefault;
      const preview = 0xFF112233;

      controller.previewDogEarColor(preview);

      expect(
        harness.container
            .read(userPreferencesControllerProvider)
            .dogEarColorArgb,
        preview,
      );
      expect(harness.overlay.colors.last, const Color(preview));
      expect(harness.store.data, isEmpty);

      controller.cancelDogEarColorPreview(original);

      expect(
        harness.container
            .read(userPreferencesControllerProvider)
            .dogEarColorArgb,
        original,
      );
      expect(harness.overlay.colors.last, const Color(original));
      expect(harness.store.data, isEmpty);
    },
  );

  test(
    'confirming a previewed color persists even when it still matches state',
    () async {
      final harness = TestHarness();
      addTearDown(harness.dispose);
      final controller = harness.container.read(
        userPreferencesControllerProvider.notifier,
      );
      const preview = 0xFF445566;

      controller.previewDogEarColor(preview);
      await controller.updateDogEarColor(preview);

      expect(harness.store.data[storageKey]!['dogEarColorArgb'], preview);
      expect(
        harness.container
            .read(userPreferencesControllerProvider)
            .dogEarColorArgb,
        preview,
      );
    },
  );

  test('dog ear size previews live and persists when committed', () async {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    final controller = harness.container.read(
      userPreferencesControllerProvider.notifier,
    );

    controller.previewDogEarSize(32);

    expect(
      harness.container.read(userPreferencesControllerProvider).dogEarSize,
      32,
    );
    expect(harness.overlay.overlaySizes.last, 32);
    expect(harness.store.data, isEmpty);

    await controller.updateDogEarSize(32);

    expect(harness.store.data[storageKey]!['dogEarSize'], 32);
    await controller.updateDogEarSize(99);

    expect(
      harness.container.read(userPreferencesControllerProvider).dogEarSize,
      UserPrefsDefaults.dogEarSizeMax,
    );
    expect(harness.overlay.overlaySizes.last, UserPrefsDefaults.dogEarSizeMax);
  });

  test('updateLanguage persists and updates tray labels immediately', () async {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    final controller = harness.container.read(
      userPreferencesControllerProvider.notifier,
    );

    await controller.updateLanguage(AppLanguage.zh);

    expect(
      harness.container.read(userPreferencesControllerProvider).language,
      AppLanguage.zh,
    );
    expect(harness.store.data[storageKey]!['language'], 'zh');
    expect(harness.tray.openLabel, '打开面板');
    expect(harness.tray.hideLabel, '隐藏面板');
    expect(harness.tray.exitLabel, '退出');

    await controller.updateLanguage(AppLanguage.en);

    expect(harness.store.data[storageKey]!['language'], 'en');
    expect(harness.tray.openLabel, 'Open panel');
    expect(harness.tray.hideLabel, 'Hide panel');
    expect(harness.tray.exitLabel, 'Exit');
  });

  test(
    'auto-pin rules deduplicate normalized paths and remove by path',
    () async {
      final harness = TestHarness();
      addTearDown(harness.dispose);
      final controller = harness.container.read(
        userPreferencesControllerProvider.notifier,
      );

      await controller.addAutoPinApps(const [
        AutoPinApp(displayName: 'Notes', executablePath: r'C:\Apps\Notes.exe'),
        AutoPinApp(
          displayName: 'Notes duplicate',
          executablePath: 'c:/apps/notes.exe',
        ),
        AutoPinApp(
          displayName: 'Terminal',
          executablePath: r'C:\Apps\Terminal.exe',
        ),
      ]);

      var apps = harness.container
          .read(userPreferencesControllerProvider)
          .autoPinApps;
      expect(apps.map((app) => app.displayName), ['Notes', 'Terminal']);
      expect(harness.store.data[storageKey]!['autoPinApps'], hasLength(2));

      await controller.removeAutoPinApps(const ['C:/APPS/NOTES.EXE']);

      apps = harness.container
          .read(userPreferencesControllerProvider)
          .autoPinApps;
      expect(apps.map((app) => app.displayName), ['Terminal']);
      expect(harness.store.data[storageKey]!['autoPinApps'], hasLength(1));
    },
  );

  test('updateShowTrayIcon keeps previous state when tray fails', () async {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    final controller = harness.container.read(
      userPreferencesControllerProvider.notifier,
    );

    harness.tray.failSetVisible = true;
    await controller.updateShowTrayIcon(false);
    expect(
      harness.container.read(userPreferencesControllerProvider).showTrayIcon,
      isTrue,
    );
    expect(harness.store.data, isEmpty);

    harness.tray.failSetVisible = false;
    await controller.updateShowTrayIcon(false);
    expect(
      harness.container.read(userPreferencesControllerProvider).showTrayIcon,
      isFalse,
    );
    expect(harness.tray.visible, isFalse);
    expect(harness.store.data[storageKey]!['showTrayIcon'], isFalse);
  });

  test('updateAutostart keeps previous state when service fails', () async {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    final controller = harness.container.read(
      userPreferencesControllerProvider.notifier,
    );

    harness.autostart.succeed = false;
    await controller.updateAutostart(true);
    expect(
      harness.container.read(userPreferencesControllerProvider).autostart,
      isFalse,
    );

    harness.autostart.succeed = true;
    await controller.updateAutostart(true);
    expect(
      harness.container.read(userPreferencesControllerProvider).autostart,
      isTrue,
    );
    expect(harness.autostart.enabled, isTrue);
    expect(harness.store.data[storageKey]!['autostart'], isTrue);
  });

  test('updateShortcut registers the new hotkey and persists', () async {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    final controller = harness.container.read(
      userPreferencesControllerProvider.notifier,
    );
    final previous = harness.container
        .read(userPreferencesControllerProvider)
        .shortcut!;
    final next = _hotKey(LogicalKeyboardKey.f9);

    await controller.updateShortcut(next);

    expect(harness.hotkeys.unregistered, [previous]);
    expect(harness.hotkeys.registered, [next]);
    expect(
      harness.container.read(userPreferencesControllerProvider).shortcut,
      next,
    );
    expect(harness.store.data[storageKey]!['shortcut'], isNotNull);
  });

  test(
    'updateShortcut restores previous hotkey when registration fails',
    () async {
      final harness = TestHarness();
      addTearDown(harness.dispose);
      final controller = harness.container.read(
        userPreferencesControllerProvider.notifier,
      );
      final previous = harness.container
          .read(userPreferencesControllerProvider)
          .shortcut!;
      final failing = _hotKey(LogicalKeyboardKey.f10);
      harness.hotkeys.failOnRegister = failing;

      await controller.updateShortcut(failing);

      expect(
        harness.container.read(userPreferencesControllerProvider).shortcut,
        previous,
      );
      expect(harness.hotkeys.registered.last, previous);
      expect(harness.store.data, isEmpty);
    },
  );

  test('updateShortcut can clear the shortcut', () async {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    final controller = harness.container.read(
      userPreferencesControllerProvider.notifier,
    );

    await controller.updateShortcut(null);

    expect(
      harness.container.read(userPreferencesControllerProvider).shortcut,
      isNull,
    );
    expect(harness.store.data[storageKey]!.containsKey('shortcut'), isTrue);
    expect(harness.store.data[storageKey]!['shortcut'], isNull);
  });

  test(
    'applyInitialEffects registers shortcut and color, and shortcut triggers pinning',
    () async {
      final initial = UserPreferencesState.initialize().copyWith(
        dogEarColorArgb: 0xFF8F4C33,
        dogEarSize: 28,
      );
      final harness = TestHarness(initial: initial);
      addTearDown(harness.dispose);
      final controller = harness.container.read(
        userPreferencesControllerProvider.notifier,
      );

      await controller.applyInitialEffects();

      expect(harness.hotkeys.registered, [initial.shortcut]);
      expect(harness.overlay.colors.last, const Color(0xFF8F4C33));
      expect(harness.overlay.overlaySizes.last, 28);
      expect(harness.autostart.calls, [false]);

      harness.hotkeys.bindings[initial.shortcut]!.call();
      expect(
        harness.container.read(windowPinningControllerProvider),
        hasLength(1),
      );
    },
  );

  test('applyInitialEffects applies saved autostart setting', () async {
    final initial = UserPreferencesState.initialize().copyWith(autostart: true);
    final harness = TestHarness(initial: initial);
    addTearDown(harness.dispose);
    final controller = harness.container.read(
      userPreferencesControllerProvider.notifier,
    );

    await controller.applyInitialEffects();

    expect(harness.autostart.calls, [true]);
    expect(harness.autostart.enabled, isTrue);
  });

  test('resetToDefaults resets state and applies side effects', () async {
    final nextShortcut = _hotKey(LogicalKeyboardKey.f9);
    final initial = UserPreferencesState.initialize().copyWith(
      shortcut: nextShortcut,
      dogEarColorArgb: 0xFF000000,
      dogEarSize: 36,
      closeToTray: false,
      showTrayIcon: false,
      autostart: true,
      themeMode: ThemeMode.dark,
      language: AppLanguage.zh,
      autoPinApps: const [
        AutoPinApp(displayName: 'Notes', executablePath: r'C:\Apps\Notes.exe'),
      ],
    );
    final harness = TestHarness(initial: initial);
    addTearDown(harness.dispose);
    harness.autostart.enabled = true;
    final controller = harness.container.read(
      userPreferencesControllerProvider.notifier,
    );

    await controller.resetToDefaults();

    final state = harness.container.read(userPreferencesControllerProvider);
    expect(state.shortcut?.key, UserPrefsDefaults.shortcutDefault.key);
    expect(state.dogEarColorArgb, UserPrefsDefaults.dogEarColorArgbDefault);
    expect(state.dogEarSize, UserPrefsDefaults.dogEarSizeDefault);
    expect(state.closeToTray, UserPrefsDefaults.closeToTrayDefault);
    expect(state.showTrayIcon, UserPrefsDefaults.showTrayIconDefault);
    expect(state.autostart, UserPrefsDefaults.autostartDefault);
    expect(state.themeMode, UserPrefsDefaults.themeModeDefault);
    expect(state.language, UserPrefsDefaults.languageDefault);
    expect(state.autoPinApps, isEmpty);
    expect(harness.tray.openLabel, isNotNull);
    expect(harness.hotkeys.unregistered, [nextShortcut]);
    expect(harness.hotkeys.registered.last, state.shortcut);
    expect(
      harness.overlay.colors.last,
      const Color(UserPrefsDefaults.dogEarColorArgbDefault),
    );
    expect(
      harness.overlay.overlaySizes.last,
      UserPrefsDefaults.dogEarSizeDefault,
    );
    expect(harness.tray.visible, isTrue);
    expect(harness.autostart.enabled, isFalse);
  });
}
