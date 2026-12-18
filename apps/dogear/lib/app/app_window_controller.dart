import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:window_manager/window_manager.dart';

import '../features/settings/application/user_preferences.dart';

part 'app_window_controller.g.dart';

enum AppWindowStatus { normal, maximized }

/// Owns main window lifecycle, close-to-tray behavior, and maximize state.
@Riverpod(keepAlive: true)
class AppWindowController extends _$AppWindowController {
  Window? _window;
  ListenerId? _listenerId;
  bool _isQuitting = false;

  @override
  AppWindowStatus build() {
    final window = WindowManager.instance.getCurrent();
    _window = window;
    if (window != null) {
      _listenerId = window.addListener(_onWindowEvent);
    }
    ref.onDispose(() {
      final window = _window;
      final listenerId = _listenerId;
      if (window != null && listenerId != null) {
        window.removeListener(listenerId);
      }
    });
    return (window?.isMaximized ?? false)
        ? AppWindowStatus.maximized
        : AppWindowStatus.normal;
  }

  Window? get _target => _window ??= WindowManager.instance.getCurrent();

  void _onWindowEvent(WindowEvent event) {
    switch (event) {
      case WindowCloseRequestedEvent():
        _handleCloseRequest(event);
      case WindowMaximizedEvent():
        state = AppWindowStatus.maximized;
      case WindowRestoredEvent():
        state = AppWindowStatus.normal;
      default:
        break;
    }
  }

  void _handleCloseRequest(WindowCloseRequestedEvent event) {
    if (_isQuitting) return;
    final closeToTray = ref.read(userPreferencesControllerProvider).closeToTray;
    if (!closeToTray) return;
    event.request.cancel();
    _target?.hide();
  }

  Future<void> show() async {
    final window = _target;
    window?.show();
    window?.focus();
  }

  Future<void> hide() async {
    _target?.hide();
  }

  Future<void> minimize() async {
    _target?.minimize();
  }

  Future<void> toggleMaximize() async {
    final window = _target;
    if (window == null) return;
    if (window.isMaximized) {
      window.unmaximize();
    } else {
      window.maximize();
    }
  }

  /// Requests a normal close, which honors the close-to-tray preference.
  Future<void> requestClose() async {
    final window = _target;
    if (window == null || !window.close()) {
      debugPrint('Failed to request window close.');
    }
  }

  /// Quits immediately regardless of the close-to-tray preference.
  Future<void> exitApp() async {
    if (_isQuitting) return;
    _isQuitting = true;
    final window = _target;
    if (window == null || !window.close()) {
      debugPrint('Failed to close window for exit.');
    }
  }
}
