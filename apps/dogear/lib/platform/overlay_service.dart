import 'dart:ui' show Color;

/// Owns the native corner overlays attached to pinned windows.
abstract interface class OverlayService {
  /// Invoked after a tracked target window is destroyed.
  void Function(int targetHandle)? onTargetDestroyed;

  /// Creates an overlay for [targetHandle]. Returns `0` on failure.
  int addOverlay(int targetHandle);

  /// Destroys the overlay for [targetHandle]. Returns whether it existed.
  bool removeOverlay(int targetHandle);

  void updateColor(Color color);

  /// Updates the logical overlay size and resizes all existing overlays.
  void updateLogicalSize(int logicalSize);

  void dispose();
}
