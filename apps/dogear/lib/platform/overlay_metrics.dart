/// Logical size of the dog ear overlay at standard 96 DPI.
const int defaultOverlayLogicalSize = 20;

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
