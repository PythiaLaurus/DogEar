import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Text styles derived from the active [AppColors].
class AppTextStyles {
  const AppTextStyles(this.colors);

  static const String _fontFamily = 'NotoSans';
  static const String _fontFamilyFallback = 'NotoSansSC';

  final AppColors colors;

  TextStyle get body => TextStyle(
    fontSize: 14,
    decoration: TextDecoration.none,
    fontWeight: FontWeight.normal,
    color: colors.textPrimary,
    fontFamily: _fontFamily,
    fontFamilyFallback: const [_fontFamilyFallback],
  );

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
