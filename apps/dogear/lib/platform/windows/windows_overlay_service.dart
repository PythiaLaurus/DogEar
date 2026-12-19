import 'dart:ffi';
import 'dart:ui' show Color;

import 'package:win32/win32.dart';

import '../overlay_service.dart';
import 'native_overlay_orchestrator.dart';
import 'native_window_bridge.dart';

class WindowsOverlayService implements OverlayService {
  WindowsOverlayService(NativeWindowBridge bridge)
    : _orchestrator = NativeOverlayOrchestrator(bridge) {
    _orchestrator.onWindowDestroyed = (hwnd) {
      onTargetDestroyed?.call(hwnd.address);
    };
  }

  final NativeOverlayOrchestrator _orchestrator;

  @override
  void Function(int targetHandle)? onTargetDestroyed;

  HWND _toHwnd(int handle) => HWND(Pointer.fromAddress(handle));

  @override
  int addOverlay(int targetHandle) {
    if (targetHandle == 0) return 0;
    return _orchestrator.addTarget(_toHwnd(targetHandle)).address;
  }

  @override
  bool removeOverlay(int targetHandle) =>
      targetHandle != 0 && _orchestrator.removeTarget(_toHwnd(targetHandle));

  @override
  void updateColor(Color color) => _orchestrator.updateOverlayColor(color);

  @override
  void updateLogicalSize(int logicalSize) =>
      _orchestrator.updateOverlayLogicalSize(logicalSize);

  @override
  void dispose() => _orchestrator.dispose();
}
