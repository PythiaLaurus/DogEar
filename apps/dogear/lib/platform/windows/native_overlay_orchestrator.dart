import 'dart:ffi';
import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

import '../overlay_metrics.dart';
import 'native_extension.dart';
import 'native_window_bridge.dart';

class NativeOverlayOrchestrator with NativeCallLogger {
  NativeOverlayOrchestrator(this._bridge);

  final NativeWindowBridge _bridge;

  @override
  String get moduleName => 'NativeOverlayOrchestrator';

  // Configurations
  static const String _kClassNamePrefix = 'RobotMachete_DogEar_Overlay_';
  late final String _className =
      '$_kClassNamePrefix${DateTime.now().millisecondsSinceEpoch}';

  /// Events the overlay needs to track for its target windows.
  static const List<int> _trackedEvents = [
    EVENT_OBJECT_DESTROY,
    EVENT_OBJECT_SHOW,
    EVENT_OBJECT_HIDE,
    EVENT_OBJECT_LOCATIONCHANGE,
  ];

  bool get isInitialized => _isClassRegistered;

  final Map<HWND, HWND> _targetToOverlay = {};
  final Map<HWND, HWND> _overlayToTarget = {};
  final Map<HWND, int> _overlaySizes = {};
  int _logicalSize = defaultOverlayLogicalSize;
  bool _isClassRegistered = false;
  HINSTANCE? _classInstance;
  final List<int> _hookHandles = [];
  NativeCallable<WinEventProc>? _hookCallback;
  HBRUSH _brushHandle = HBRUSH(nullptr);
  int _brushAlpha = 255;

  /// Called after a tracked target window is destroyed.
  void Function(HWND targetHwnd)? onWindowDestroyed;

  HWND getOverlayHwnd(HWND targetHwnd) =>
      _targetToOverlay[targetHwnd] ?? HWND_NULL;

  HWND getTargetHwnd(HWND overlayHwnd) =>
      _overlayToTarget[overlayHwnd] ?? HWND_NULL;

  /// Adds a new target window to be tracked.
  ///
  /// Returns the overlay window handle if successful, or [HWND_NULL] on failure.
  HWND addTarget(HWND targetHwnd) {
    if (targetHwnd.isNull || _shouldIgnoreWindow(targetHwnd)) {
      log('addTarget', NativeError.getSuccessWin32Result(HWND_NULL));
      return HWND_NULL;
    }

    if (!_isClassRegistered && !init()) {
      return HWND_NULL;
    }

    final isFirstTarget = _targetToOverlay.isEmpty;
    if (isFirstTarget) {
      _startHook();
    }

    final hInst = _bridge.getModuleHandle(null);
    final overlaySize = _overlaySizeForTarget(targetHwnd);
    // Tool window hides from taskbar/Alt+Tab; topmost, no-activate, layered
    // and transparent give a click-through marker that never takes focus.
    final overlayHwnd = _bridge.createWindowEx(
      WS_EX_TOOLWINDOW |
          WS_EX_TOPMOST |
          WS_EX_NOACTIVATE |
          WS_EX_LAYERED |
          WS_EX_TRANSPARENT,
      _className,
      '',
      WS_POPUP | WS_VISIBLE,
      0,
      0,
      overlaySize,
      overlaySize,
      HWND_NULL,
      HMENU(nullptr),
      HINSTANCE(hInst),
      nullptr,
    );
    if (overlayHwnd.isNull) {
      log('addTarget', NativeError.getSuccessWin32Result(HWND_NULL));
      return HWND_NULL;
    }

    _bridge.setLayeredWindowAttributes(
      overlayHwnd,
      COLORREF(0),
      _brushAlpha,
      LWA_ALPHA,
    );

    // The background brush is class-wide; set it once the class has a window.
    if (isFirstTarget && _brushHandle.isNotNull) {
      _bridge.setClassLongPtr(
        overlayHwnd,
        GCLP_HBRBACKGROUND,
        _brushHandle.address,
      );
    }

    _targetToOverlay[targetHwnd] = overlayHwnd;
    _overlayToTarget[overlayHwnd] = targetHwnd;
    _overlaySizes[overlayHwnd] = overlaySize;

    // The system takes ownership of the region handle after SetWindowRgn.
    _bridge.setWindowRgn(
      overlayHwnd,
      _bridge.createPolygonRgn(_overlayPoints(overlaySize)),
      true,
    );

    _updateOverlayPosition(targetHwnd, overlayHwnd);

    // An owned window is destroyed automatically with its owner.
    _bridge.setWindowOwner(overlayHwnd, targetHwnd);
    _bridge.setForegroundWindow(targetHwnd);

    log('addTarget', NativeError.getSuccessWin32Result(overlayHwnd));
    return overlayHwnd;
  }

  /// Ignores already tracked windows, our own overlays, tool windows, and
  /// windows that are not visible.
  bool _shouldIgnoreWindow(HWND hwnd) {
    if (_targetToOverlay.containsKey(hwnd) ||
        _overlayToTarget.containsKey(hwnd)) {
      return true;
    }
    final className = _bridge.getClassName(hwnd);
    if (className?.startsWith(_kClassNamePrefix) ?? true) {
      return true;
    }

    final styleResult = GetWindowLongPtr(hwnd, GWL_EXSTYLE);
    if ((styleResult.value & WS_EX_TOOLWINDOW) != 0) {
      return true;
    }

    return !_bridge.isWindowVisible(hwnd);
  }

  /// Removes a tracked target window.
  bool removeTarget(HWND targetHwnd) {
    final overlayHwnd = _targetToOverlay.remove(targetHwnd);
    if (overlayHwnd == null) {
      log('removeTarget', NativeError.getSuccessWin32Result(false));
      return false;
    }

    _overlayToTarget.remove(overlayHwnd);
    _overlaySizes.remove(overlayHwnd);
    _bridge.destroyWindow(overlayHwnd);

    if (_targetToOverlay.isEmpty) {
      _stopHook();
    }

    log('removeTarget', NativeError.getSuccessWin32Result(true));
    return true;
  }

  /// Updates the logical overlay size and resizes every tracked overlay.
  void updateOverlayLogicalSize(int logicalSize) {
    final nextSize = clampOverlayLogicalSize(logicalSize);
    if (nextSize == _logicalSize) return;
    _logicalSize = nextSize;

    for (final entry in _targetToOverlay.entries) {
      _updateOverlayPosition(entry.key, entry.value);
    }

    log('updateOverlayLogicalSize', NativeError.noneResult);
  }

  /// Updates overlay color.
  void updateOverlayColor(Color color) {
    final r = (color.r * 255).toInt();
    final g = (color.g * 255).toInt();
    final b = (color.b * 255).toInt();
    final a = (color.a * 255).toInt();

    // Windows COLORREF uses BGR order.
    final colorRef = r | (g << 8) | (b << 16);
    final newBrush = CreateSolidBrush(COLORREF(colorRef));

    if (_targetToOverlay.isNotEmpty) {
      final overlayHwnd = _targetToOverlay.values.first;
      _bridge.setClassLongPtr(
        overlayHwnd,
        GCLP_HBRBACKGROUND,
        newBrush.address,
      );

      if (_brushAlpha != a) {
        for (final overlay in _targetToOverlay.values) {
          _bridge.setLayeredWindowAttributes(
            overlay,
            COLORREF(0),
            a,
            LWA_ALPHA,
          );
        }
      }

      for (final overlay in _targetToOverlay.values) {
        _bridge.invalidateRect(overlay, nullptr, true);
      }
    }

    if (_brushHandle.isNotNull) _brushHandle.close();
    _brushHandle = newBrush;
    _brushAlpha = a;

    log('updateOverlayColor', NativeError.noneResult);
  }

  /// Registers the overlay window class. Called automatically by [addTarget].
  bool init() {
    if (_isClassRegistered) return false;

    final classNamePtr = _className.toNativeUtf16();
    final hInst = _bridge.getModuleHandle(null);
    final wndClass = calloc<WNDCLASS>();

    try {
      wndClass.ref.style = CS_HREDRAW | CS_VREDRAW;
      wndClass.ref.lpfnWndProc = DefWindowProcWPtr;
      wndClass.ref.cbClsExtra = 0;
      wndClass.ref.cbWndExtra = 0;
      wndClass.ref.hInstance = HINSTANCE(hInst);
      wndClass.ref.hIcon = HICON(nullptr);
      wndClass.ref.hCursor = LoadCursor(null, IDC_ARROW).value;
      // A null background brush makes invalidate/resize redraw without flashing.
      wndClass.ref.hbrBackground = HBRUSH(nullptr);
      wndClass.ref.lpszMenuName = PWSTR(nullptr);
      wndClass.ref.lpszClassName = PWSTR(classNamePtr);

      if (_bridge.registerClass(wndClass.ref) != 0) {
        _isClassRegistered = true;
        _classInstance = HINSTANCE(hInst);
      }
    } finally {
      free(wndClass);
      free(classNamePtr);
    }

    log('init', NativeError.getSuccessWin32Result(_isClassRegistered));
    return _isClassRegistered;
  }

  /// Releases hooks, overlay windows, brush, and window class.
  void dispose() {
    _stopHook();
    _hookCallback?.close();
    _hookCallback = null;

    for (final overlay in _targetToOverlay.values) {
      _bridge.destroyWindow(overlay);
    }
    _targetToOverlay.clear();
    _overlayToTarget.clear();
    _overlaySizes.clear();

    if (_brushHandle.isNotNull) {
      _brushHandle.close();
      _brushHandle = HBRUSH(nullptr);
    }

    if (_isClassRegistered && _classInstance != null) {
      _bridge.unregisterClass(_className, _classInstance!);
      _isClassRegistered = false;
      _classInstance = null;
    }
  }

  // The native trampoline is static, so it needs a way back to the live
  // orchestrator. Only one orchestrator exists per process.
  static NativeOverlayOrchestrator? _activeInstance;

  void _startHook() {
    if (_hookHandles.isNotEmpty) return;

    _activeInstance = this;
    _hookCallback ??= NativeCallable<WinEventProc>.listener(
      _staticHookCallback,
    );
    final funcPtr = _hookCallback!.nativeFunction;

    for (final event in _trackedEvents) {
      final hook = _bridge.setWinEventHook(
        event,
        event,
        0,
        funcPtr,
        0,
        0,
        WINEVENT_OUTOFCONTEXT,
      );
      if (hook != 0) _hookHandles.add(hook);
    }

    log(
      '_startHook',
      NativeError.getSuccessWin32Result(
        _hookHandles.length == _trackedEvents.length,
      ),
    );
  }

  void _stopHook() {
    if (_hookHandles.isEmpty) return;
    for (final hook in _hookHandles) {
      _bridge.unhookWinEvent(hook);
    }
    _hookHandles.clear();
    if (_activeInstance == this) _activeInstance = null;
  }

  /// Win32 calls this static trampoline; it forwards to the active instance.
  static void _staticHookCallback(
    int hWinEventHook,
    int event,
    int hwnd,
    int idObject,
    int idChild,
    int dwEventThread,
    int dwmsEventTime,
  ) {
    // OBJID_WINDOW (0) is the window itself, not a child control.
    if (idObject != OBJID_WINDOW) return;
    _activeInstance?._handleWindowEvent(event, HWND(Pointer.fromAddress(hwnd)));
  }

  void _handleWindowEvent(int event, HWND targetHwnd) {
    final overlayHwnd = _targetToOverlay[targetHwnd];
    if (overlayHwnd == null) return;

    switch (event) {
      case EVENT_OBJECT_DESTROY:
        removeTarget(targetHwnd);
        onWindowDestroyed?.call(targetHwnd);
        break;
      case EVENT_OBJECT_HIDE:
        _bridge.showWindow(overlayHwnd, SW_HIDE);
        break;
      case EVENT_OBJECT_SHOW:
        if (_bridge.isWindowVisible(targetHwnd)) {
          _bridge.showWindow(overlayHwnd, SW_SHOWNOACTIVATE);
          _updateOverlayPosition(targetHwnd, overlayHwnd);
        }
        break;
      case EVENT_OBJECT_LOCATIONCHANGE:
        _updateOverlayPosition(targetHwnd, overlayHwnd);
        break;
    }
  }

  int _overlaySizeForTarget(HWND targetHwnd) => overlayPixelSizeForDpi(
    GetDpiForWindow(targetHwnd),
    logicalSize: _logicalSize,
  );

  List<math.Point<int>> _overlayPoints(int size) => [
    math.Point(0, 0),
    math.Point(size, 0),
    math.Point(size, size),
  ];

  void _updateOverlayPosition(HWND targetHwnd, HWND overlayHwnd) {
    final rect = _bridge.getWindowRect(targetHwnd);
    if (rect == null) return;

    final size = _overlaySizeForTarget(targetHwnd);
    if (_overlaySizes[overlayHwnd] != size) {
      _overlaySizes[overlayHwnd] = size;
      _bridge.setWindowRgn(
        overlayHwnd,
        _bridge.createPolygonRgn(_overlayPoints(size)),
        true,
      );
    }
    final x = rect.left + rect.width - size;
    final y = rect.top;

    _bridge.setWindowPos(
      overlayHwnd,
      HWND_TOPMOST,
      x,
      y,
      size,
      size,
      SWP_NOACTIVATE | SWP_NOOWNERZORDER,
    );
  }
}
