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

/// Descriptive information about a top-level application window.
class WindowInfo {
  const WindowInfo({
    required this.handle,
    required this.title,
    required this.processName,
    required this.executablePath,
  });

  final int handle;
  final String title;
  final String processName;
  final String executablePath;
}

/// Win32 window queries and mutations exposed to the application layer.
abstract interface class WindowService {
  int get foregroundWindowHandle;

  ToggleTopmostResult toggleUnderCursorTopmost();
  String? getProcessName(int windowHandle);
  bool setTopmost(int windowHandle, bool topmost);
  bool setForegroundWindow(int windowHandle);

  /// Returns title, process name, and executable path for [windowHandle].
  WindowInfo? describeWindow(int windowHandle);

  /// Lists visible top-level windows with a non-empty title.
  List<WindowInfo> listVisibleWindows();

  /// Registers a callback invoked when a top-level window becomes visible.
  void setWindowShownHandler(void Function(WindowInfo window)? handler);

  void dispose();
}
