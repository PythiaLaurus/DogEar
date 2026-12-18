import 'package:dogear/core/theme/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('app accent follows the selected color in light and dark themes', () {
    const accent = Color(0xFF2266DD);
    final light = buildAppTheme(Brightness.light, accent);
    final dark = buildAppTheme(Brightness.dark, accent);

    expect(light.colorScheme.primary, accent);
    expect(dark.colorScheme.primary, accent);
    expect(light.brightness, Brightness.light);
    expect(dark.brightness, Brightness.dark);
    expect(light.colorScheme.onPrimary, Colors.white);
  });

  test('theme text styles use the bundled Simplified Chinese fallback', () {
    final theme = buildAppTheme(Brightness.light, const Color(0xFF8F4C33));

    expect(theme.textTheme.bodyMedium?.fontFamily, appFontFamily);
    expect(theme.textTheme.labelLarge?.fontFamily, appFontFamily);
    expect(
      theme.textTheme.bodyMedium?.fontFamilyFallback,
      containsAll(appFontFamilyFallback),
    );
    expect(
      theme.primaryTextTheme.bodyMedium?.fontFamilyFallback,
      containsAll(appFontFamilyFallback),
    );
  });
}
