import 'dart:ui' show Color;

import 'package:dogear/core/widgets/color_picker/utils/color_hex_extention.dart';
import 'package:dogear/features/settings/domain/user_preferences_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Color.toHexString formats RGB, RGBA and ARGB', () {
    const color = Color(0x80123456);

    expect(color.toHexString(), '#123456');
    expect(color.toHexString(order: ColorHexOrder.RGBA), '#12345680');
    expect(color.toHexString(order: ColorHexOrder.ARGB), '#80123456');
    expect(
      color.toHexString(order: ColorHexOrder.RGB, withLeadingHash: false),
      '123456',
    );
  });

  test('UserPreferencesState uses expected defaults', () {
    final state = UserPreferencesState.initialize();

    expect(state.shortcut, UserPrefsDefaults.shortcutDefault);
    expect(state.dogEarColorArgb, UserPrefsDefaults.dogEarColorArgbDefault);
    expect(state.closeToTray, UserPrefsDefaults.closeToTrayDefault);
    expect(state.showTrayIcon, UserPrefsDefaults.showTrayIconDefault);
    expect(state.autostart, UserPrefsDefaults.autostartDefault);
    expect(state.language, UserPrefsDefaults.languageDefault);
    expect(state.autoPinApps, isEmpty);
  });
}
