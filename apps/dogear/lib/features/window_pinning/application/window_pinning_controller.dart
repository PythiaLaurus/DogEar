import 'dart:ui' show Color;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../platform/providers.dart';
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
    return const [];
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
      final overlayHandle = overlay.addOverlay(result.windowHandle);
      if (overlayHandle == 0) return;

      final pinned = PinnedWindow(
        handle: result.windowHandle,
        processName:
            windows.getProcessName(result.windowHandle) ?? _unknownProcess,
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

  void updateOverlayColor(Color color) {
    ref.read(overlayServiceProvider).updateColor(color);
  }

  void _handleTargetDestroyed(int handle) {
    _removeFromState(handle);
  }

  void _removeFromState(int handle) {
    if (!state.any((window) => window.handle == handle)) return;
    state = state.where((window) => window.handle != handle).toList();
  }
}
