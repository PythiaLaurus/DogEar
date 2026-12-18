import 'package:material_ui/material_ui.dart';

/// Application palette attached to [ThemeData] as a [ThemeExtension].
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.primary,
    required this.background,
    required this.onHover,
    required this.onFocus,
    required this.widgetDisabled,
    required this.textPrimary,
    required this.textDisabled,
  });

  static const AppColors light = AppColors(
    primary: Color.fromRGBO(243, 243, 243, 1),
    background: Color(0xFFFFFFFF),
    onHover: Color.fromRGBO(237, 237, 237, 1),
    onFocus: Color.fromRGBO(234, 234, 234, 1),
    widgetDisabled: Color.fromRGBO(228, 228, 228, 1),
    textPrimary: Color.fromRGBO(26, 26, 26, 1),
    textDisabled: Color(0xFF9E9E9E),
  );

  static const AppColors dark = AppColors(
    primary: Color(0xFF121212),
    background: Color(0xFF1F1F1F),
    onHover: Color(0xFF333333),
    onFocus: Color(0xFF444444),
    widgetDisabled: Color(0xFF555555),
    textPrimary: Color(0xFFFFFFFF),
    textDisabled: Color(0xFFAAAAAA),
  );

  final Color primary;
  final Color background;
  final Color onHover;
  final Color onFocus;
  final Color widgetDisabled;
  final Color textPrimary;
  final Color textDisabled;

  WidgetStateProperty<Color?> stateResolved({
    Color? hoverColor,
    Color? pressedColor,
    required Color normalColor,
  }) {
    return WidgetStateProperty.resolveWith((state) {
      if (pressedColor != null && state.contains(WidgetState.pressed)) {
        return pressedColor;
      }
      if (hoverColor != null && state.contains(WidgetState.hovered)) {
        return hoverColor;
      }
      return normalColor;
    });
  }

  @override
  AppColors copyWith({
    Color? primary,
    Color? background,
    Color? onHover,
    Color? onFocus,
    Color? widgetDisabled,
    Color? textPrimary,
    Color? textDisabled,
  }) {
    return AppColors(
      primary: primary ?? this.primary,
      background: background ?? this.background,
      onHover: onHover ?? this.onHover,
      onFocus: onFocus ?? this.onFocus,
      widgetDisabled: widgetDisabled ?? this.widgetDisabled,
      textPrimary: textPrimary ?? this.textPrimary,
      textDisabled: textDisabled ?? this.textDisabled,
    );
  }

  @override
  AppColors lerp(covariant AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      primary: Color.lerp(primary, other.primary, t)!,
      background: Color.lerp(background, other.background, t)!,
      onHover: Color.lerp(onHover, other.onHover, t)!,
      onFocus: Color.lerp(onFocus, other.onFocus, t)!,
      widgetDisabled: Color.lerp(widgetDisabled, other.widgetDisabled, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textDisabled: Color.lerp(textDisabled, other.textDisabled, t)!,
    );
  }
}
