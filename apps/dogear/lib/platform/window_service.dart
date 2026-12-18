/// Result of toggling topmost state for the window under the cursor.
class ToggleTopmostResult {
  const ToggleTopmostResult({
    required this.windowHandle,
    required this.shouldTopmost,
    required this.isSuccess,
  });

  final int windowHandle;
  final bool shouldTopmost;
  final bool isSuccess;
}

/// Win32 window queries and mutations exposed to the application layer.
abstract interface class WindowService {
  int get foregroundWindowHandle;
  int get activeWindowHandle;

  ToggleTopmostResult toggleUnderCursorTopmost();
  String? getProcessName(int windowHandle);
  bool setTopmost(int windowHandle, bool topmost);
  bool setForegroundWindow(int windowHandle);
  bool isWindowDocked(int windowHandle);
}
