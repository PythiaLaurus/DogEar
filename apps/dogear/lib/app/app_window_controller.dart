import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:window_manager/window_manager.dart';

import '../features/settings/application/user_preferences.dart';
import '../platform/providers.dart';

part 'app_window_controller.g.dart';

enum AppWindowStatus { normal, maximized, fullScreen, docked }

/// Owns main window lifecycle, close-to-tray behavior, and display state.
@Riverpod(keepAlive: true)
class AppWindowController extends _$AppWindowController with WindowListener {
  bool _isQuitting = false;
  int _windowHandle = 0;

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
      final isFullScreen = await windowManager.isFullScreen();
      final isMaximized = await windowManager.isMaximized();
      if (isFullScreen) {
        state = AppWindowStatus.fullScreen;
      } else if (isMaximized) {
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
    _updateDocked();
  }

  @override
  void onWindowEnterFullScreen() {
    state = AppWindowStatus.fullScreen;
  }

  @override
  void onWindowLeaveFullScreen() {
    state = AppWindowStatus.normal;
    _updateDocked();
  }

  @override
  void onWindowRestore() {
    state = AppWindowStatus.normal;
    _updateDocked();
  }

  @override
  void onWindowMoved() {
    _updateDocked();
  }

  @override
  void onWindowResized() {
    _updateDocked();
  }

  @override
  void onWindowDocked() {
    if (state != AppWindowStatus.maximized &&
        state != AppWindowStatus.fullScreen) {
      state = AppWindowStatus.docked;
    }
  }

  @override
  void onWindowUndocked() {
    if (state == AppWindowStatus.docked) {
      state = AppWindowStatus.normal;
    }
  }

  void _updateDocked() {
    if (state == AppWindowStatus.maximized ||
        state == AppWindowStatus.fullScreen) {
      return;
    }

    final windows = ref.read(windowServiceProvider);
    if (_windowHandle == 0) {
      _windowHandle = windows.activeWindowHandle;
    }
    if (_windowHandle == 0) return;

    final isDocked = windows.isWindowDocked(_windowHandle);
    if (isDocked) {
      if (state != AppWindowStatus.docked) {
        state = AppWindowStatus.docked;
      }
    } else if (state == AppWindowStatus.docked) {
      state = AppWindowStatus.normal;
    }
  }
}
