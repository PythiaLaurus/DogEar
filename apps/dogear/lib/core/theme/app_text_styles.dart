import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Primary Latin font family bundled with the application.
const String appFontFamily = 'NotoSans';

/// Simplified Chinese fallback used for CJK glyphs.
const List<String> appFontFamilyFallback = ['NotoSansSC'];

/// Text styles derived from the active [AppColors].
class AppTextStyles {
  const AppTextStyles(this.colors);

  final AppColors colors;

  TextStyle get body => TextStyle(
    fontSize: 14,
    decoration: TextDecoration.none,
    fontWeight: FontWeight.normal,
    color: colors.textPrimary,
    fontFamily: appFontFamily,
    fontFamilyFallback: appFontFamilyFallback,
  );

  /// Shared style for compact selectable controls such as theme and language.
  TextStyle get control => body;

  TextStyle get bodySmall => body.copyWith(fontSize: 12);
  TextStyle get bodyExtraSmall => body.copyWith(fontSize: 10);
  TextStyle get bodyLarge => body.copyWith(fontSize: 16);
  TextStyle get bodyExtraLarge => body.copyWith(fontSize: 18);
  TextStyle get title => body.copyWith(fontSize: 20);
  TextStyle get titleLarge => body.copyWith(fontSize: 24);
  TextStyle get headline => body.copyWith(fontSize: 32);
  TextStyle get headlineLarge => body.copyWith(fontSize: 48);
}

extension AppThemeContext on BuildContext {
  AppColors get appColors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.light;

  AppTextStyles get appTextStyles => AppTextStyles(appColors);
}
