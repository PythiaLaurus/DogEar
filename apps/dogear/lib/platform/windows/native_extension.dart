// ignore_for_file: constant_identifier_names, non_constant_identifier_names, camel_case_types

// Win32 functions, types, and constants not exposed by package:win32.

import 'dart:ffi';

import 'package:flutter/foundation.dart' show debugPrint, protected;
import 'package:win32/win32.dart';

final _user32 = DynamicLibrary.open('user32.dll');
final _gdi32 = DynamicLibrary.open('gdi32.dll');

typedef WinEventProc =
    Void Function(
      IntPtr hWinEventHook,
      Int32 event,
      IntPtr hwnd,
      Int32 idObject,
      Int32 idChild,
      Int32 dwEventThread,
      Int32 dwmsEventTime,
    );

/// A [NativeError] logger mixin. Logging only runs in debug builds.
mixin NativeCallLogger {
  /// Name of the module using this mixin.
  String get moduleName;

  @protected
  void log(String function, Win32Result result) {
    assert(() {
      final win32Error = result.error;
      final String detail;
      if (win32Error.isOk) {
        detail = 'No error';
      } else {
        final message = win32Error.toHRESULT().message;
        detail = message.isEmpty ? 'Unknown error' : message;
      }
      debugPrint(
        '[$moduleName] $function() returns ${result.value} | '
        'code: $win32Error | $detail',
      );
      return true;
    }());
  }
}

extension type const NativeError._(
  ({String function, Win32Result win32Result}) _
) {
  static const noneResult = Win32Result(value: 'Nothing', error: ERROR_SUCCESS);

  static Win32Result getSuccessWin32Result(Object value) =>
      Win32Result(value: value, error: ERROR_SUCCESS);

  static Win32Result getExceptionWin32Result(WindowsException e) =>
      Win32Result(value: 'Exception', error: WIN32_ERROR(e.hr));
}

/// Null HWND (0).
final HWND_NULL = HWND(nullptr);

// Event IDs as their names.
const int EVENT_OBJECT_DESTROY = 0x8001;
const int EVENT_OBJECT_SHOW = 0x8002;
const int EVENT_OBJECT_HIDE = 0x8003;
const int EVENT_OBJECT_LOCATIONCHANGE = 0x800B;

/// Run callback in our Dart thread, not the thread that triggers the callback.
const int WINEVENT_OUTOFCONTEXT = 0x0000;

/// Fully filled polygon fill mode.
const int WINDING = 2;

/// Native pointer for DefWindowProcW in user32.dll.
Pointer<NativeFunction<WNDPROC>> get DefWindowProcWPtr => _DefWindowProcW;
final _DefWindowProcW = _user32.lookup<NativeFunction<WNDPROC>>(
  'DefWindowProcW',
);

int SetWinEventHook(
  int eventMin,
  int eventMax,
  int hmodWinEventProc,
  Pointer<NativeFunction<WinEventProc>> pfnWinEventProc,
  int idProcess,
  int idThread,
  int dwFlags,
) => _SetWinEventHook(
  eventMin,
  eventMax,
  hmodWinEventProc,
  pfnWinEventProc,
  idProcess,
  idThread,
  dwFlags,
);
final _SetWinEventHook = _user32
    .lookupFunction<
      IntPtr Function(
        Int32,
        Int32,
        IntPtr,
        Pointer<NativeFunction<WinEventProc>>,
        Int32,
        Int32,
        Int32,
      ),
      int Function(
        int,
        int,
        int,
        Pointer<NativeFunction<WinEventProc>>,
        int,
        int,
        int,
      )
    >('SetWinEventHook');

int UnhookWinEvent(int hWinEventHook) => _UnhookWinEvent(hWinEventHook);
final _UnhookWinEvent = _user32
    .lookupFunction<Int32 Function(IntPtr), int Function(int)>(
      'UnhookWinEvent',
    );

int CreatePolygonRgn(Pointer<POINT> lpPoints, int nCount, int iPolyFillMode) =>
    _CreatePolygonRgn(lpPoints, nCount, iPolyFillMode);
final _CreatePolygonRgn = _gdi32
    .lookupFunction<
      IntPtr Function(Pointer<POINT>, Int32, Int32),
      int Function(Pointer<POINT>, int, int)
    >('CreatePolygonRgn');
