import 'dart:ui' show Color;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:hotkey_manager/hotkey_manager.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../platform/autostart_service.dart';
import '../../../platform/hotkey_service.dart';
import '../../../platform/tray_service.dart';
import '../../window_pinning/application/window_pinning_controller.dart';
import '../data/preferences_repository.dart';
import '../domain/user_preferences_state.dart';

export '../domain/settings_items.dart';
export '../domain/user_preferences_state.dart';

part 'user_preferences.g.dart';

@Riverpod(keepAlive: true)
class UserPreferencesController extends _$UserPreferencesController {
  @override
  UserPreferencesState build() {
    return ref.watch(initialPreferencesProvider);
  }

  PreferencesRepository get _repository =>
      ref.read(preferencesRepositoryProvider);

  /// Applies saved hotkey, overlay color, and autostart after startup (called once).
  Future<void> applyInitialEffects() async {
    try {
      await _replaceShortcut(oldShortcut: null, newShortcut: state.shortcut);
    } catch (error) {
      debugPrint('Failed to register initial shortcut: $error');
    }
    _applyOverlayColor(state.dogEarColorArgb);
    try {
      final applied = await ref
          .read(autostartServiceProvider)
          .setEnabled(state.autostart);
      if (!applied) {
        debugPrint('Failed to apply autostart setting.');
      }
    } catch (error) {
      debugPrint('Failed to apply autostart setting: $error');
    }
  }

  /// Updates the global shortcut. Keeps the previous shortcut on failure.
  Future<void> updateShortcut(HotKey? hotKey) async {
    final previous = state.shortcut;
    if (previous == hotKey) return;

    try {
      await _replaceShortcut(oldShortcut: previous, newShortcut: hotKey);
    } catch (error) {
      debugPrint('Failed to update shortcut: $error');
      await _restoreShortcut(previous);
      return;
    }
    await _commit(state.copyWith(shortcut: hotKey));
  }

  Future<void> _replaceShortcut({
    required HotKey? oldShortcut,
    required HotKey? newShortcut,
  }) async {
    final service = ref.read(hotkeyServiceProvider);
    if (oldShortcut != null) {
      await service.unregister(oldShortcut);
    }
    if (newShortcut != null) {
      await service.register(newShortcut, _triggerPinToggle);
    }
  }

  Future<void> _restoreShortcut(HotKey? shortcut) async {
    if (shortcut == null) return;
    try {
      await ref
          .read(hotkeyServiceProvider)
          .register(shortcut, _triggerPinToggle);
    } catch (error) {
      debugPrint('Failed to restore previous shortcut: $error');
    }
  }

  void _triggerPinToggle() {
    ref.read(windowPinningControllerProvider.notifier).toggleUnderCursor();
  }

  /// Updates the dog ear color and applies it to existing overlays.
  Future<void> updateDogEarColor(int argb) async {
    if (state.dogEarColorArgb == argb) return;
    _applyOverlayColor(argb);
    await _commit(state.copyWith(dogEarColorArgb: argb));
  }

  void _applyOverlayColor(int argb) {
    ref
        .read(windowPinningControllerProvider.notifier)
        .updateOverlayColor(Color(argb));
  }

  Future<void> updateThemeMode(ThemeMode themeMode) async {
    if (state.themeMode == themeMode) return;
    await _commit(state.copyWith(themeMode: themeMode));
  }

  Future<void> updateCloseToTray(bool value) async {
    if (state.closeToTray == value) return;
    await _commit(state.copyWith(closeToTray: value));
  }

  /// Shows or hides the tray icon. Keeps the previous state on failure.
  Future<void> updateShowTrayIcon(bool value) async {
    if (state.showTrayIcon == value) return;
    try {
      await ref.read(trayServiceProvider).setVisible(value);
    } catch (error) {
      debugPrint('Failed to update tray visibility: $error');
      return;
    }
    await _commit(state.copyWith(showTrayIcon: value));
  }

  /// Enables or disables autostart. Keeps the previous state on failure.
  Future<void> updateAutostart(bool value) async {
    if (state.autostart == value) return;
    var succeeded = false;
    try {
      succeeded = await ref.read(autostartServiceProvider).setEnabled(value);
    } catch (error) {
      debugPrint('Failed to update autostart: $error');
    }
    if (!succeeded) return;
    await _commit(state.copyWith(autostart: value));
  }

  /// Resets preferences to defaults. A side effect that fails keeps its
  /// previous value so state always matches the platform.
  Future<void> resetToDefaults() async {
    final defaults = UserPreferencesState.initialize();
    final previous = state;
    var next = defaults;

    try {
      await _replaceShortcut(
        oldShortcut: previous.shortcut,
        newShortcut: defaults.shortcut,
      );
    } catch (error) {
      debugPrint('Failed to reset shortcut: $error');
      await _restoreShortcut(previous.shortcut);
      next = next.copyWith(shortcut: previous.shortcut);
    }

    _applyOverlayColor(defaults.dogEarColorArgb);

    try {
      await ref.read(trayServiceProvider).setVisible(defaults.showTrayIcon);
    } catch (error) {
      debugPrint('Failed to reset tray visibility: $error');
      next = next.copyWith(showTrayIcon: previous.showTrayIcon);
    }

    if (previous.autostart != defaults.autostart) {
      var succeeded = false;
      try {
        succeeded = await ref
            .read(autostartServiceProvider)
            .setEnabled(defaults.autostart);
      } catch (error) {
        debugPrint('Failed to reset autostart: $error');
      }
      if (!succeeded) {
        next = next.copyWith(autostart: previous.autostart);
      }
    }

    await _commit(next);
  }

  Future<void> _commit(UserPreferencesState next) async {
    state = next;
    await _repository.save(next);
  }
}
