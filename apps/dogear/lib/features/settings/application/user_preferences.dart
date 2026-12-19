import 'dart:ui' show Color;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:hotkey_manager/hotkey_manager.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../platform/autostart_service.dart';
import '../../../platform/hotkey_service.dart';
import '../../../platform/overlay_metrics.dart';
import '../../../platform/providers.dart';
import '../../../platform/tray_service.dart';
import '../../window_pinning/application/pin_toggle_provider.dart';
import '../data/preferences_repository.dart';
import '../domain/auto_pin_app.dart';
import '../domain/user_preferences_state.dart';

export '../domain/auto_pin_app.dart';
export '../domain/settings_items.dart';
export '../domain/user_preferences_state.dart';

part 'user_preferences.g.dart';

@Riverpod(keepAlive: true)
class UserPreferencesController extends _$UserPreferencesController {
  bool _colorPreviewActive = false;
  bool _sizePreviewActive = false;

  @override
  UserPreferencesState build() {
    return ref.watch(initialPreferencesProvider);
  }

  PreferencesRepository get _repository =>
      ref.read(preferencesRepositoryProvider);

  /// Applies saved hotkey, overlay color, overlay size, and autostart after startup.
  Future<void> applyInitialEffects() async {
    try {
      await _replaceShortcut(oldShortcut: null, newShortcut: state.shortcut);
    } catch (error) {
      debugPrint('Failed to register initial shortcut: $error');
    }
    _applyOverlayColor(state.dogEarColorArgb);
    _applyOverlaySize(state.dogEarSize);
    await _applyTrayLabels(state.language);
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

  Future<void> _applyTrayLabels(AppLanguage language) async {
    final l10n = AppLocalizations.resolve(language);
    try {
      await ref
          .read(trayServiceProvider)
          .setLabels(
            open: l10n.t('tray.open'),
            hide: l10n.t('tray.hide'),
            exit: l10n.t('tray.exit'),
          );
    } catch (error) {
      debugPrint('Failed to update tray labels: $error');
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
    ref.read(pinToggleProvider)();
  }

  /// Previews a dog ear color while the picker is open without persisting it.
  ///
  /// Updates both the overlay and the in-memory preference so the app theme
  /// follows the picker selection live.
  void previewDogEarColor(int argb) {
    if (state.dogEarColorArgb == argb) return;
    _colorPreviewActive = true;
    _applyOverlayColor(argb);
    state = state.copyWith(dogEarColorArgb: argb);
  }

  /// Restores the original color when the picker is cancelled.
  void cancelDogEarColorPreview(int argb) {
    if (!_colorPreviewActive) return;
    _colorPreviewActive = false;
    _applyOverlayColor(argb);
    if (state.dogEarColorArgb != argb) {
      state = state.copyWith(dogEarColorArgb: argb);
    }
  }

  /// Updates the dog ear color, applies it to existing overlays, and persists.
  Future<void> updateDogEarColor(int argb) async {
    if (!_colorPreviewActive && state.dogEarColorArgb == argb) return;
    _colorPreviewActive = false;
    _applyOverlayColor(argb);
    await _commit(state.copyWith(dogEarColorArgb: argb));
  }

  void _applyOverlayColor(int argb) {
    ref.read(overlayServiceProvider).updateColor(Color(argb));
  }

  /// Previews a dog ear size while dragging without persisting it.
  void previewDogEarSize(int size) {
    final normalized = clampOverlayLogicalSize(size);
    if (state.dogEarSize == normalized) return;
    _sizePreviewActive = true;
    _applyOverlaySize(normalized);
    state = state.copyWith(dogEarSize: normalized);
  }

  /// Applies the selected dog ear size to existing overlays and persists it.
  Future<void> updateDogEarSize(int size) async {
    final normalized = clampOverlayLogicalSize(size);
    if (!_sizePreviewActive && state.dogEarSize == normalized) return;
    _sizePreviewActive = false;
    _applyOverlaySize(normalized);
    await _commit(state.copyWith(dogEarSize: normalized));
  }

  void _applyOverlaySize(int size) {
    ref
        .read(overlayServiceProvider)
        .updateLogicalSize(clampOverlayLogicalSize(size));
  }

  Future<void> updateThemeMode(ThemeMode themeMode) async {
    if (state.themeMode == themeMode) return;
    await _commit(state.copyWith(themeMode: themeMode));
  }

  Future<void> updateLanguage(AppLanguage language) async {
    if (state.language == language) return;
    await _commit(state.copyWith(language: language));
    await _applyTrayLabels(language);
  }

  Future<void> addAutoPinApps(Iterable<AutoPinApp> apps) async {
    final current = state.autoPinApps;
    final seen = current
        .map((app) => normalizeExecutablePath(app.executablePath))
        .toSet();
    final next = [...current];
    for (final app in apps) {
      final path = app.executablePath.trim();
      if (path.isEmpty) continue;
      if (!seen.add(normalizeExecutablePath(path))) continue;
      next.add(app);
    }
    if (next.length == current.length) return;
    await _commit(state.copyWith(autoPinApps: next));
  }

  Future<void> removeAutoPinApps(Iterable<String> paths) async {
    final keys = paths.map(normalizeExecutablePath).toSet();
    final current = state.autoPinApps;
    final next = current
        .where(
          (app) => !keys.contains(normalizeExecutablePath(app.executablePath)),
        )
        .toList(growable: false);
    if (next.length == current.length) return;
    await _commit(state.copyWith(autoPinApps: next));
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
    _colorPreviewActive = false;
    _applyOverlaySize(defaults.dogEarSize);
    _sizePreviewActive = false;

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
    await _applyTrayLabels(next.language);
  }

  Future<void> _commit(UserPreferencesState next) async {
    state = next;
    await _repository.save(next);
  }
}
