import 'package:flutter/foundation.dart' show immutable;

/// A window pinned to topmost with an overlay marker.
@immutable
class PinnedWindow {
  const PinnedWindow({
    required this.handle,
    required this.title,
    required this.processName,
    required this.executablePath,
  });

  /// Opaque native window handle; `0` is never valid.
  final int handle;

  /// Visible title of the pinned window.
  final String title;

  /// Executable base name of the pinned window's process.
  final String processName;

  /// Full executable path of the pinned window's process, when available.
  final String executablePath;
}
