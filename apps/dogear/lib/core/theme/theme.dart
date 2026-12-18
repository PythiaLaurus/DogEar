import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

export 'app_colors.dart';
export 'app_text_styles.dart';
export 'text_style_extension.dart';
export 'widget_extension.dart';

/// Builds the light or dark application theme with DogEar's custom palette.
ThemeData buildAppTheme(Brightness brightness) {
  final colors = brightness == Brightness.dark
      ? AppColors.dark
      : AppColors.light;
  final baseTheme = ThemeData.from(
    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.brown,
      brightness: brightness,
    ),
  );

  return baseTheme.copyWith(
    extensions: [colors],
    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    listTileTheme: baseTheme.listTileTheme.copyWith(
      contentPadding: const EdgeInsets.fromLTRB(12, 0, 0, 0),
    ),
    textSelectionTheme: baseTheme.textSelectionTheme.copyWith(
      selectionColor: colors.onHover,
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(visualDensity: VisualDensity.comfortable),
    ),
  );
}
