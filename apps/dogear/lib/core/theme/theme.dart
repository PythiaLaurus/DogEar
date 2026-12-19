import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';

export 'app_colors.dart';
export 'app_text_styles.dart';
export 'text_style_extension.dart';
export 'widget_extension.dart';

/// Builds the light or dark application theme with DogEar's custom palette.
///
/// [accentColor] is the Dog Ear overlay color, used as the app's accent.
ThemeData buildAppTheme(Brightness brightness, Color accentColor) {
  final colors = brightness == Brightness.dark
      ? AppColors.dark
      : AppColors.light;
  final accent = Color(0xFF000000 | (accentColor.toARGB32() & 0xFFFFFF));
  final onAccent =
      ThemeData.estimateBrightnessForColor(accent) == Brightness.dark
      ? Colors.white
      : Colors.black;
  final colorScheme = ColorScheme.fromSeed(
    seedColor: accent,
    brightness: brightness,
  ).copyWith(primary: accent, onPrimary: onAccent);
  final baseTheme = ThemeData.from(colorScheme: colorScheme);
  TextStyle? withBundledFont(TextStyle? style) => style?.copyWith(
    fontFamily: appFontFamily,
    fontFamilyFallback: appFontFamilyFallback,
  );

  return baseTheme.copyWith(
    textTheme: baseTheme.textTheme.apply(
      fontFamily: appFontFamily,
      fontFamilyFallback: appFontFamilyFallback,
    ),
    primaryTextTheme: baseTheme.primaryTextTheme.apply(
      fontFamily: appFontFamily,
      fontFamilyFallback: appFontFamilyFallback,
    ),
    extensions: [colors],
    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    listTileTheme: baseTheme.listTileTheme.copyWith(
      contentPadding: const EdgeInsets.fromLTRB(12, 0, 0, 0),
      titleTextStyle: withBundledFont(baseTheme.listTileTheme.titleTextStyle),
      subtitleTextStyle: withBundledFont(
        baseTheme.listTileTheme.subtitleTextStyle,
      ),
    ),
    textSelectionTheme: baseTheme.textSelectionTheme.copyWith(
      selectionColor: colors.onHover,
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        visualDensity: VisualDensity.comfortable,
        enabledMouseCursor: SystemMouseCursors.click,
        disabledMouseCursor: MouseCursor.defer,
      ),
    ),
  );
}
