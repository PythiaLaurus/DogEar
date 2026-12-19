/// Minimum logical size of the dog ear overlay at standard 96 DPI.
const int minOverlayLogicalSize = 12;

/// Maximum logical size of the dog ear overlay at standard 96 DPI.
const int maxOverlayLogicalSize = 40;

/// Default logical size of the dog ear overlay at standard 96 DPI.
const int defaultOverlayLogicalSize = 20;

/// Restricts a dog ear logical size to the supported range.
int clampOverlayLogicalSize(int size) {
  if (size < minOverlayLogicalSize) return minOverlayLogicalSize;
  if (size > maxOverlayLogicalSize) return maxOverlayLogicalSize;
  return size;
}

/// Converts the overlay's logical size to physical pixels for [dpi].
///
/// A non-positive [dpi] falls back to the standard 96 DPI baseline.
int overlayPixelSizeForDpi(
  int dpi, {
  int logicalSize = defaultOverlayLogicalSize,
}) {
  final effectiveDpi = dpi > 0 ? dpi : 96;
  final scaled = (logicalSize * effectiveDpi / 96.0).round();
  return scaled > 1 ? scaled : 1;
}
