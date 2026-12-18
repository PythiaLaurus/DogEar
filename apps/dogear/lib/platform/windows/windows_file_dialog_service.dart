import 'dart:ffi';
import 'dart:isolate';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

import '../file_dialog_service.dart';

/// Native Windows Open File dialog filtered to executables.
///
/// The dialog runs on a worker isolate because the Win32 common dialog blocks
/// its calling thread until the user closes it.
class WindowsFileDialogService implements FileDialogService {
  @override
  Future<String?> pickExecutable() {
    final owner = _ownerWindowHandle();
    return Isolate.run(() => _pickExecutable(owner));
  }

  /// Returns the foreground window handle when it belongs to this process.
  int _ownerWindowHandle() {
    final foreground = GetForegroundWindow();
    if (foreground.isNull) return 0;

    final pidPtr = calloc<Uint32>();
    try {
      GetWindowThreadProcessId(foreground, pidPtr);
      if (pidPtr.value != GetCurrentProcessId()) return 0;
      return foreground.address;
    } finally {
      free(pidPtr);
    }
  }
}

String? _pickExecutable(int ownerHandle) {
  final ofnPtr = calloc<OPENFILENAME>();
  final fileBuffer = calloc<Uint16>(MAX_PATH).cast<Utf16>();
  const filterParts = [
    'Executable files (*.exe)',
    '*.exe',
    'All files (*.*)',
    '*.*',
  ];
  final filterCodeUnits = <int>[
    for (final part in filterParts) ...[...part.codeUnits, 0],
    0,
  ];
  final filterPtr = calloc<Uint16>(filterCodeUnits.length);
  try {
    for (var i = 0; i < filterCodeUnits.length; i++) {
      filterPtr[i] = filterCodeUnits[i];
    }
    final ofn = ofnPtr.ref;
    ofn.lStructSize = sizeOf<OPENFILENAME>();
    ofn.hwndOwner = HWND(Pointer.fromAddress(ownerHandle));
    ofn.lpstrFilter = PWSTR(filterPtr.cast<Utf16>());
    ofn.lpstrFile = PWSTR(fileBuffer);
    ofn.nMaxFile = MAX_PATH;
    ofn.Flags = const OPEN_FILENAME_FLAGS(
      0x80000 | // OFN_EXPLORER
          0x1000 | // OFN_FILEMUSTEXIST
          0x800 | // OFN_PATHMUSTEXIST
          0x4 | // OFN_HIDEREADONLY
          0x8, // OFN_NOCHANGEDIR
    );
    if (!GetOpenFileName(ofnPtr)) return null;
    final path = fileBuffer.toDartString().trim();
    return path.isEmpty ? null : path;
  } finally {
    free(ofnPtr);
    free(fileBuffer);
    free(filterPtr);
  }
}
