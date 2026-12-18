import 'package:flutter/foundation.dart' show immutable;

/// A window pinned to topmost with an overlay marker.
@immutable
class PinnedWindow {
  const PinnedWindow({required this.handle, required this.processName});

  /// Opaque native window handle; `0` is never valid.
  final int handle;

  /// Executable name of the pinned window's process.
  final String processName;
}
