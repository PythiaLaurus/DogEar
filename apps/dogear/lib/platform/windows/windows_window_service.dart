import 'dart:ffi';

import 'package:win32/win32.dart';

import '../window_service.dart';
import 'native_window_bridge.dart';

class WindowsWindowService implements WindowService {
  WindowsWindowService(this._bridge);

  final NativeWindowBridge _bridge;

  HWND _toHwnd(int handle) => HWND(Pointer.fromAddress(handle));

  @override
  int get foregroundWindowHandle =>
      _bridge.getForegroundWindowHandle().address;

  @override
  int get activeWindowHandle => _bridge.getActiveWindowHandle().address;

  @override
  ToggleTopmostResult toggleUnderCursorTopmost() {
    final result = _bridge.toggleUnderCursorWindowTopmost();
    return ToggleTopmostResult(
      windowHandle: result.hwnd.address,
      shouldTopmost: result.shouldTopmost,
      isSuccess: result.isSuccess,
    );
  }

  @override
  String? getProcessName(int windowHandle) =>
      windowHandle == 0 ? null : _bridge.getProcessName(_toHwnd(windowHandle));

  @override
  bool setTopmost(int windowHandle, bool topmost) =>
      _bridge.setTopmost(_toHwnd(windowHandle), topmost);

  @override
  bool setForegroundWindow(int windowHandle) =>
      _bridge.setForegroundWindow(_toHwnd(windowHandle));

  @override
  bool isWindowDocked(int windowHandle) =>
      windowHandle != 0 && _bridge.isWindowDocked(_toHwnd(windowHandle));
}
