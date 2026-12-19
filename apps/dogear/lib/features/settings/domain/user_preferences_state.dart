import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:hotkey_manager/hotkey_manager.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:flutter/services.dart' show LogicalKeyboardKey;

import '../../../../l10n/app_language.dart';
import '../../../platform/overlay_metrics.dart';
import 'auto_pin_app.dart';

part 'user_preferences_state.freezed.dart';
part 'user_preferences_state.g.dart';

@freezed
abstract class UserPreferencesState with _$UserPreferencesState {
  const factory UserPreferencesState({
    HotKey? shortcut,
    @Default(UserPrefsDefaults.dogEarColorArgbDefault) int dogEarColorArgb,
    @Default(UserPrefsDefaults.dogEarSizeDefault) int dogEarSize,
    @Default(UserPrefsDefaults.closeToTrayDefault) bool closeToTray,
    @Default(UserPrefsDefaults.showTrayIconDefault) bool showTrayIcon,
    @Default(UserPrefsDefaults.autostartDefault) bool autostart,
    @Default(UserPrefsDefaults.themeModeDefault) ThemeMode themeMode,
    @Default(UserPrefsDefaults.languageDefault) AppLanguage language,
    @Default(UserPrefsDefaults.autoPinAppsDefault) List<AutoPinApp> autoPinApps,
  }) = _UserPreferencesState;

  factory UserPreferencesState.initialize() =>
      UserPreferencesState(shortcut: UserPrefsDefaults.shortcutDefault);

  factory UserPreferencesState.fromJson(Map<String, dynamic> json) =>
      _$UserPreferencesStateFromJson(json);
}

abstract final class UserPrefsDefaults {
  static final HotKey shortcutDefault = HotKey(
    key: LogicalKeyboardKey.home,
    modifiers: [HotKeyModifier.control, HotKeyModifier.alt],
    scope: HotKeyScope.system,
  );
  static const int dogEarColorArgbDefault = 0xFF8F4C33;
  static const int dogEarSizeDefault = defaultOverlayLogicalSize;
  static const int dogEarSizeMin = minOverlayLogicalSize;
  static const int dogEarSizeMax = maxOverlayLogicalSize;
  static const bool closeToTrayDefault = true;
  static const bool showTrayIconDefault = true;
  static const bool autostartDefault = false;
  static const ThemeMode themeModeDefault = ThemeMode.system;
  static const AppLanguage languageDefault = AppLanguage.system;
  static const List<AutoPinApp> autoPinAppsDefault = [];
}
