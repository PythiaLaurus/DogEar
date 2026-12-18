import 'package:flutter/foundation.dart' show debugPrint;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../features/settings/application/user_preferences.dart';
import '../features/window_pinning/application/window_pinning_controller.dart';
import '../platform/hotkey_service.dart';
import '../platform/tray_service.dart';
import 'app_window_controller.dart';

part 'app_startup.g.dart';

/// One-shot startup orchestration after the first frame.
@Riverpod(keepAlive: true)
class AppStartup extends _$AppStartup {
  bool _started = false;

  @override
  bool build() => false;

  Future<void> initialize() async {
    if (_started) return;
    _started = true;

    try {
      final windowController = ref.read(appWindowControllerProvider.notifier);
      final tray = ref.read(trayServiceProvider);
      await tray.initialize(
        onShow: windowController.show,
        onHide: windowController.hide,
        onExit: windowController.exitApp,
      );

      final preferences = ref.read(userPreferencesControllerProvider);
      await tray.setVisible(preferences.showTrayIcon);
      await ref.read(hotkeyServiceProvider).unregisterAll();
      await ref
          .read(userPreferencesControllerProvider.notifier)
          .applyInitialEffects();
      ref.read(windowPinningControllerProvider.notifier).reconcileAutoPinApps();
      state = true;
    } catch (error) {
      debugPrint('Application startup failed: $error');
    }
  }
}
