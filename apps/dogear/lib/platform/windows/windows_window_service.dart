import 'dart:ffi';

import 'package:win32/win32.dart';

import '../window_service.dart';
import 'native_window_bridge.dart';

class WindowsWindowService implements WindowService {
  WindowsWindowService(this._bridge);

  final NativeWindowBridge _bridge;
  void Function(WindowInfo window)? _windowShownHandler;

  HWND _toHwnd(int handle) => HWND(Pointer.fromAddress(handle));

  @override
  int get foregroundWindowHandle => _bridge.getForegroundWindowHandle().address;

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
  WindowInfo? describeWindow(int windowHandle) =>
      windowHandle == 0 ? null : _describe(_toHwnd(windowHandle));

  @override
  List<WindowInfo> listVisibleWindows() => _bridge
      .listVisibleWindowHandles()
      .map((hwnd) => _describe(hwnd))
      .whereType<WindowInfo>()
      .toList(growable: false);

  @override
  void setWindowShownHandler(void Function(WindowInfo window)? handler) {
    _windowShownHandler = handler;
    _bridge.setWindowShownHandler(
      handler == null
          ? null
          : (hwnd) {
              // A window can be shown before its title is assigned, so title is
              // not required for newly shown window notifications.
              final info = _describe(hwnd, requireTitle: false);
              if (info != null) _windowShownHandler?.call(info);
            },
    );
  }

  WindowInfo? _describe(HWND hwnd, {bool requireTitle = true}) {
    final title = _bridge.getWindowTitle(hwnd)?.trim() ?? '';
    if (requireTitle && title.isEmpty) return null;
    final processName = _bridge.getProcessName(hwnd)?.trim() ?? '';
    final executablePath = _bridge.getExecutablePath(hwnd)?.trim() ?? '';
    if (processName.isEmpty && executablePath.isEmpty) return null;
    return WindowInfo(
      handle: hwnd.address,
      title: title.isEmpty ? processName : title,
      processName: processName,
      executablePath: executablePath,
    );
  }

  @override
  void dispose() {
    _windowShownHandler = null;
    _bridge.setWindowShownHandler(null);
  }
}
