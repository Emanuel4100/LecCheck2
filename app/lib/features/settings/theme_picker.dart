import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_color_utilities/material_color_utilities.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/adaptive.dart';
import '../../app/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/colors.dart';
import '../../app/theme/motion.dart';
import '../../app/theme/wallpaper_colors.dart';
import '../../core/icons/lec_icons.dart';
import '../../l10n/gen/app_localizations.dart';

/// Settings → Appearance: every theme as a small picture of LecCheck in its
/// colors, all in view.
class ThemePicker extends ConsumerWidget {
  const ThemePicker({super.key});

  static const _gap = 12.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final appearance = ref.watch(appearanceProvider);
    final custom = appearance.customColor;
    final brightness = switch (appearance.mode) {
      ThemeMode.light => Brightness.light,
      ThemeMode.dark => Brightness.dark,
      ThemeMode.system => MediaQuery.platformBrightnessOf(context),
    };
    final wallpaper = WallpaperColors.of(context, brightness);
    // iPhone has no wallpaper colors; desktops offer their accent color.
    final presets = [
      for (final p in ThemePreset.values)
        if (p != ThemePreset.wallpaper || !AppIdiom.isIOS) p,
    ];
    String name(ThemePreset p) => switch (p) {
      ThemePreset.wallpaper =>
        AppIdiom.isDesktop ? l.presetAccent : l.presetWallpaper,
      ThemePreset.paper => l.presetPaper,
      ThemePreset.lagoon => l.presetLagoon,
      ThemePreset.forest => l.presetForest,
      ThemePreset.blossom => l.presetBlossom,
      ThemePreset.grape => l.presetGrape,
      ThemePreset.custom => l.presetCustom,
    };

    Future<void> pickCustom() async {
      final color = await showDialog<Color>(
        context: context,
        builder: (_) => _CustomColorDialog(initial: custom),
      );
      if (color != null) {
        ref.read(appearanceProvider.notifier).setCustom(color);
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          // As many as fit at 84 or wider: 4 on a phone, all on a desktop.
          final columns = ((width + _gap) / (84 + _gap)).floor().clamp(
            2,
            presets.length,
          );
          final tile = ((width - _gap * (columns - 1)) / columns)
              .floorToDouble()
              .clamp(0.0, 132.0);
          return Wrap(
            spacing: _gap,
            runSpacing: _gap,
            children: [
              for (final preset in presets)
                SizedBox(
                  key: ValueKey('preset-${preset.name}'),
                  width: tile,
                  child: _ThemeTile(
                    scheme: AppTheme.scheme(
                      preset: preset,
                      brightness: brightness,
                      wallpaperScheme: wallpaper,
                      customSeed: custom,
                      pureBlack: appearance.pureBlack,
                    ),
                    selected: preset == appearance.preset,
                    // Custom before a color was picked: an icon instead.
                    unpicked: preset == ThemePreset.custom && custom == null,
                    label: name(preset),
                    onTap: preset == ThemePreset.custom
                        ? pickCustom
                        : () => ref
                              .read(appearanceProvider.notifier)
                              .setPreset(preset),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// One theme in the picker: its preview, ringed when chosen, and its name.
class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.scheme,
    required this.selected,
    required this.unpicked,
    required this.label,
    required this.onTap,
  });

  final ColorScheme scheme;
  final bool selected;
  final bool unpicked;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final motion = AppMotion.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Column(
          children: [
            AnimatedContainer(
              duration: motion.medium,
              curve: motion.spatialFast,
              height: 112,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: selected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.primary.withValues(alpha: 0),
                  width: 3,
                ),
              ),
              child: unpicked
                  ? DecoratedBox(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Icon(
                          LecIcons.palette,
                          color: theme.colorScheme.primary,
                          size: 28,
                        ),
                      ),
                    )
                  : ThemePreview(scheme: scheme),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 4, 2, 6),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: selected ? FontWeight.w700 : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A small drawing of LecCheck in a theme's colors: a title, a class card
/// and a bit of Week.
class ThemePreview extends StatelessWidget {
  const ThemePreview({super.key, required this.scheme});

  final ColorScheme scheme;

  /// Week's classes: a course color, and the space above and below it.
  static const _week = [
    ('ocean', 0.0, 9.0),
    ('sun', 10.0, 0.0),
    ('grape', 4.0, 4.0),
    ('mint', 0.0, 14.0),
  ];

  @override
  Widget build(BuildContext context) {
    final courses = CourseColors.build(scheme.brightness);
    Widget line(Color color, double width, double height) =>
        FractionallySizedBox(
          widthFactor: width,
          alignment: AlignmentDirectional.centerStart,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(height / 2),
            ),
          ),
        );
    return RepaintBoundary(
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              line(scheme.primary, 0.55, 6),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    line(scheme.onSurface, 0.75, 4),
                    const SizedBox(height: 4),
                    line(scheme.onSurfaceVariant, 0.5, 4),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, (key, above, below)) in _week.indexed) ...[
                      if (i > 0) const SizedBox(width: 3),
                      Expanded(
                        child: Container(
                          margin: EdgeInsets.only(top: above, bottom: below),
                          decoration: BoxDecoration(
                            color: courses.tone(key).container,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Picks the Custom theme's color: a hue slider over a rainbow, and the
/// theme it makes. Returns the color on Save, null on Cancel.
class _CustomColorDialog extends StatefulWidget {
  const _CustomColorDialog({this.initial});

  final Color? initial;

  @override
  State<_CustomColorDialog> createState() => _CustomColorDialogState();
}

class _CustomColorDialogState extends State<_CustomColorDialog> {
  late double _hue = Hct.fromInt(
    (widget.initial ?? ThemePreset.defaultSeed).toARGB32(),
  ).hue;

  /// A vivid color of [hue]: the theme is built from it, so chroma and
  /// tone only need to be lively enough for every hue.
  static Color _color(double hue) => Color(Hct.from(hue, 48, 50).toInt());

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final color = _color(_hue);
    // Only the scheme, not a whole theme, on every slider step. Uncached:
    // dragging would fill the cache with hues nobody keeps.
    final scheme = ColorScheme.fromSeed(
      seedColor: color,
      brightness: Theme.of(context).brightness,
    );
    return AlertDialog(
      title: Text(l.customColorTitle),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: 112, child: ThemePreview(scheme: scheme)),
            const SizedBox(height: 20),
            Padding(
              // Lines the rainbow up with the slider's track.
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Container(
                height: 12,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  gradient: LinearGradient(
                    colors: [
                      for (var h = 0; h <= 360; h += 30) _color(h.toDouble()),
                    ],
                  ),
                ),
              ),
            ),
            Slider(
              value: _hue,
              max: 360,
              activeColor: color,
              onChanged: (v) => setState(() => _hue = v),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(color),
          child: Text(l.save),
        ),
      ],
    );
  }
}
