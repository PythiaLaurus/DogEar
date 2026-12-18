import 'dart:ui' show Color;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../platform/providers.dart';
import '../../../platform/window_service.dart';
import '../../settings/application/user_preferences.dart';
import '../domain/pinned_window.dart';

part 'window_pinning_controller.g.dart';

@Riverpod(keepAlive: true)
class WindowPinningController extends _$WindowPinningController {
  static const String _unknownProcess = 'Unknown';

  @override
  List<PinnedWindow> build() {
    final overlay = ref.watch(overlayServiceProvider);
    overlay.onTargetDestroyed = _handleTargetDestroyed;
    ref.onDispose(() => overlay.onTargetDestroyed = null);

    final windows = ref.watch(windowServiceProvider);
    windows.setWindowShownHandler(_handleWindowShown);
    ref.onDispose(() => windows.setWindowShownHandler(null));

    ref.listen<List<AutoPinApp>>(
      userPreferencesControllerProvider.select((prefs) => prefs.autoPinApps),
      (_, next) => _reconcileAutoPinApps(next),
    );

    return const [];
  }

  /// Pins visible windows that match the saved auto-pin applications.
  void reconcileAutoPinApps() {
    _reconcileAutoPinApps(
      ref.read(userPreferencesControllerProvider).autoPinApps,
    );
  }

  /// Toggles topmost state and the overlay for the window under the cursor.
  void toggleUnderCursor() {
    final windows = ref.read(windowServiceProvider);
    final overlay = ref.read(overlayServiceProvider);
    final previousForeground = windows.foregroundWindowHandle;

    final result = windows.toggleUnderCursorTopmost();
    if (!result.isSuccess || result.windowHandle == 0) {
      debugPrint('Failed to toggle topmost for window ${result.windowHandle}');
      return;
    }

    if (result.shouldTopmost) {
      final info = windows.describeWindow(result.windowHandle);
      final processName = info?.processName.isNotEmpty == true
          ? info!.processName
          : windows.getProcessName(result.windowHandle) ?? _unknownProcess;
      final title = info?.title.isNotEmpty == true ? info!.title : processName;

      final overlayHandle = overlay.addOverlay(result.windowHandle);
      if (overlayHandle == 0) return;

      final pinned = PinnedWindow(
        handle: result.windowHandle,
        title: title,
        processName: processName,
        executablePath: info?.executablePath ?? '',
      );
      state = [
        ...state.where((window) => window.handle != pinned.handle),
        pinned,
      ];
    } else {
      overlay.removeOverlay(result.windowHandle);
      _removeFromState(result.windowHandle);
      if (previousForeground != 0 &&
          previousForeground != result.windowHandle) {
        windows.setForegroundWindow(previousForeground);
      }
    }
  }

  /// Unpins one tracked window and removes its overlay.
  void unpin(int handle) {
    if (!state.any((window) => window.handle == handle)) return;
    final windows = ref.read(windowServiceProvider);
    final overlay = ref.read(overlayServiceProvider);
    windows.setTopmost(handle, false);
    overlay.removeOverlay(handle);
    _removeFromState(handle);
  }

  /// Unpins every handle in [handles].
  void unpinMany(Iterable<int> handles) {
    for (final handle in handles.toList(growable: false)) {
      unpin(handle);
    }
  }

  void updateOverlayColor(Color color) {
    ref.read(overlayServiceProvider).updateColor(color);
  }

  void _reconcileAutoPinApps(List<AutoPinApp> apps) {
    if (apps.isEmpty) return;
    final targets = apps
        .map((app) => normalizeExecutablePath(app.executablePath))
        .where((path) => path.isNotEmpty)
        .toSet();
    if (targets.isEmpty) return;

    final windows = ref.read(windowServiceProvider);
    final pinnedHandles = state.map((window) => window.handle).toSet();
    for (final info in windows.listVisibleWindows()) {
      if (pinnedHandles.contains(info.handle)) continue;
      if (!targets.contains(normalizeExecutablePath(info.executablePath))) {
        continue;
      }
      _pinWatchedWindow(info);
    }
  }

  void _handleWindowShown(WindowInfo info) {
    final apps = ref.read(userPreferencesControllerProvider).autoPinApps;
    if (apps.isEmpty) return;
    final path = normalizeExecutablePath(info.executablePath);
    if (path.isEmpty) return;
    final matches = apps.any(
      (app) => normalizeExecutablePath(app.executablePath) == path,
    );
    if (!matches) return;
    _pinWatchedWindow(info);
  }

  void _pinWatchedWindow(WindowInfo info) {
    if (info.handle == 0 ||
        state.any((window) => window.handle == info.handle)) {
      return;
    }
    final windows = ref.read(windowServiceProvider);
    final overlay = ref.read(overlayServiceProvider);
    if (!windows.setTopmost(info.handle, true)) return;
    final overlayHandle = overlay.addOverlay(info.handle);
    if (overlayHandle == 0) {
      windows.setTopmost(info.handle, false);
      return;
    }
    state = [
      ...state,
      PinnedWindow(
        handle: info.handle,
        title: info.title.isNotEmpty ? info.title : info.processName,
        processName: info.processName,
        executablePath: info.executablePath,
      ),
    ];
  }

  void _handleTargetDestroyed(int handle) {
    _removeFromState(handle);
  }

  void _removeFromState(int handle) {
    if (!state.any((window) => window.handle == handle)) return;
    state = state.where((window) => window.handle != handle).toList();
  }
}
