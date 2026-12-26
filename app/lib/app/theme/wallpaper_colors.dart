import 'package:material_ui/material_ui.dart';

/// The color schemes the platform makes from the wallpaper or its accent
/// color, for the theme picker's preview. Null where it gives none.
class WallpaperColors extends InheritedWidget {
  const WallpaperColors({
    super.key,
    required this.light,
    required this.dark,
    required super.child,
  });

  final ColorScheme? light;
  final ColorScheme? dark;

  static ColorScheme? of(BuildContext context, Brightness brightness) {
    final colors = context
        .dependOnInheritedWidgetOfExactType<WallpaperColors>();
    return brightness == Brightness.light ? colors?.light : colors?.dark;
  }

  @override
  bool updateShouldNotify(WallpaperColors old) =>
      old.light != light || old.dark != dark;
}
