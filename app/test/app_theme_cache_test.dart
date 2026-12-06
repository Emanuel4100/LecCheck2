import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/app/theme/app_theme.dart';
import 'package:leccheck/app/theme/colors.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('schemes are cached and match fromSeed', () {
    final a = AppTheme.scheme(
      preset: ThemePreset.forest,
      brightness: Brightness.dark,
    );
    final b = AppTheme.scheme(
      preset: ThemePreset.forest,
      brightness: Brightness.dark,
    );
    expect(identical(a, b), isTrue);
    expect(
      a,
      ColorScheme.fromSeed(
        seedColor: ThemePreset.forest.seed,
        brightness: Brightness.dark,
        dynamicSchemeVariant: ThemePreset.forest.variant,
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
