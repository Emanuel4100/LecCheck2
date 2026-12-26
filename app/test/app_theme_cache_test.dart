import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/app/theme/app_theme.dart';
import 'package:leccheck/app/theme/colors.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('schemes are cached; a custom color is fromSeed', () {
    ColorScheme custom() => AppTheme.scheme(
      preset: ThemePreset.custom,
      brightness: Brightness.dark,
      customSeed: const Color(0xFF33AA55),
    );
    expect(identical(custom(), custom()), isTrue);
    expect(
      custom(),
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF33AA55),
        brightness: Brightness.dark,
      ),
    );
  });

  test('themes are cached per input', () {
    ThemeData build({bool pureBlack = false, Color? custom}) => AppTheme.build(
      preset: ThemePreset.custom,
      brightness: Brightness.dark,
      customSeed: custom,
      pureBlack: pureBlack,
    );
    expect(identical(build(), build()), isTrue);
    expect(identical(build(), build(pureBlack: true)), isFalse);
    expect(build(pureBlack: true).colorScheme.surface, Colors.black);
    const red = Color(0xFFD32F2F);
    expect(
      build(custom: red).colorScheme.primary,
      isNot(build().colorScheme.primary),
    );
  });
}
