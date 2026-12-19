import 'package:dogear/platform/overlay_metrics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('overlay scales from 96 DPI baseline by target window DPI', () {
    expect(overlayPixelSizeForDpi(96), 20);
    expect(overlayPixelSizeForDpi(120), 25);
    expect(overlayPixelSizeForDpi(144), 30);
    expect(overlayPixelSizeForDpi(192), 40);
    expect(overlayPixelSizeForDpi(192, logicalSize: 30), 60);
  });

  test('overlay handles invalid DPI and never shrinks below one pixel', () {
    expect(overlayPixelSizeForDpi(0), defaultOverlayLogicalSize);
    expect(overlayPixelSizeForDpi(-96), defaultOverlayLogicalSize);
    expect(overlayPixelSizeForDpi(1, logicalSize: 1), 1);
  });

  test('overlay logical size is clamped to the supported range', () {
    expect(clampOverlayLogicalSize(4), minOverlayLogicalSize);
    expect(clampOverlayLogicalSize(30), 30);
    expect(clampOverlayLogicalSize(80), maxOverlayLogicalSize);
  });
}
