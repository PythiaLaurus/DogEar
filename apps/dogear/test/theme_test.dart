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
  });
}
