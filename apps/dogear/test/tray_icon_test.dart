import 'package:dogear/platform/tray_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('trayIconPngSizeFor picks the exact or nearest pre-rendered size', () {
    expect(trayIconPngSizeFor(16), 16);
    expect(trayIconPngSizeFor(32), 32);
    expect(trayIconPngSizeFor(48), 48);
    expect(trayIconPngSizeFor(33), 32);
    expect(trayIconPngSizeFor(35), 36);
    expect(trayIconPngSizeFor(100), 80);
  });
}
