import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:window_manager/window_manager.dart';

import '../features/settings/application/user_preferences.dart';

part 'app_window_controller.g.dart';

enum AppWindowStatus { normal, maximized }

/// Owns main window lifecycle, close-to-tray behavior, and maximize state.
@Riverpod(keepAlive: true)
class AppWindowController extends _$AppWindowController with WindowListener {
  bool _isQuitting = false;

  @override
  AppWindowStatus build() {
    windowManager.addListener(this);
    ref.onDispose(() => windowManager.removeListener(this));
    unawaited(_initialize());
    return AppWindowStatus.normal;
  }

  Future<void> _initialize() async {
    try {
      await windowManager.setPreventClose(true);
      if (await windowManager.isMaximized()) {
        state = AppWindowStatus.maximized;
      }
    } catch (error) {
      debugPrint('Failed to initialize window state: $error');
    }
  }

  Future<void> show() async {
    await windowManager.show();
    await windowManager.focus();
  }

  Future<void> hide() async {
    await windowManager.hide();
  }

  Future<void> minimize() async {
    await windowManager.minimize();
  }

  Future<void> toggleMaximize() async {
    if (await windowManager.isMaximized()) {
      await windowManager.unmaximize();
    } else {
      await windowManager.maximize();
    }
  }

  /// Requests a normal close, which honors the close-to-tray preference.
  Future<void> requestClose() async {
    await windowManager.close();
  }

  /// Quits immediately regardless of the close-to-tray preference.
  Future<void> exitApp() async {
    if (_isQuitting) return;
    _isQuitting = true;
    await windowManager.setPreventClose(false);
    await windowManager.destroy();
  }

  @override
  void onWindowClose() {
    unawaited(_handleCloseRequest());
  }

  Future<void> _handleCloseRequest() async {
    if (_isQuitting) return;
    final closeToTray = ref
        .read(userPreferencesControllerProvider)
        .closeToTray;
    if (closeToTray) {
      await windowManager.hide();
    } else {
      await exitApp();
    }
  }

  @override
  void onWindowMaximize() {
    state = AppWindowStatus.maximized;
  }

  @override
  void onWindowUnmaximize() {
    state = AppWindowStatus.normal;
  }

  @override
  void onWindowRestore() {
    state = AppWindowStatus.normal;
  }
}
