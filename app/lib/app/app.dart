import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/settings/update_notices.dart';
import '../l10n/gen/app_localizations.dart';
import 'format.dart';
import 'providers.dart';
import 'router.dart';
import 'sync_providers.dart';
import 'theme/app_theme.dart';
import 'theme/theme_cross_fade.dart';
import 'theme/wallpaper_colors.dart';
import 'widgets/common.dart';
import 'window_frame.dart';
import 'widgets/corner_messages.dart';

class LecCheckApp extends ConsumerWidget {
  const LecCheckApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(appearanceProvider);
    // Keeps the sync engine alive while signed in.
    ref.watch(syncEngineProvider);
    final router = ref.watch(routerProvider);
    // A sign-in brought semesters from the account: ask which to open.
    ref.listen(semesterChoiceProvider, (_, ask) {
      if (!ask) return;
      ref.read(semesterChoiceProvider.notifier).clear();
      router.push('/choose-semester');
    });
    final use24h = ref.watch(userPrefsProvider.select((p) => p.value?.use24h));

    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) => WallpaperColors(
        light: lightDynamic?.harmonized(),
        dark: darkDynamic?.harmonized(),
        child: MaterialApp.router(
          title: 'LecCheck',
          debugShowCheckedModeBanner: false,
          routerConfig: router,
          theme: AppTheme.build(
            preset: appearance.preset,
            brightness: Brightness.light,
            wallpaperScheme: lightDynamic?.harmonized(),
            customSeed: appearance.customColor,
          ),
          darkTheme: AppTheme.build(
            preset: appearance.preset,
            brightness: Brightness.dark,
            wallpaperScheme: darkDynamic?.harmonized(),
            customSeed: appearance.customColor,
            pureBlack: appearance.pureBlack,
          ),
          themeMode: appearance.mode,
          // ThemeCrossFade fades a theme change: MaterialApp's own animation
          // rebuilds the whole app on every frame of it (lost frames).
          themeAnimationStyle: AnimationStyle.noAnimation,
          locale: appearance.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          builder: (context, child) => ThemeCrossFade(
            child: AnnotatedRegion<SystemUiOverlayStyle>(
              // System bar style for screens without an app bar (and the bottom
              // navigation bar area everywhere).
              value: Theme.of(context).appBarTheme.systemOverlayStyle!,
              child: WindowFrameTheme(
                brightness: Theme.of(context).brightness,
                child: FmtScope(
                  fmt: Fmt.shared(
                    Localizations.localeOf(context).toLanguageTag(),
                    use24h:
                        use24h ?? MediaQuery.alwaysUse24HourFormatOf(context),
                  ),
                  // Some framework widgets still use package:flutter/material; the
                  // bridge lets them resolve our material_ui theme (without it,
                  // small details change on many screens, e.g. desktop Week).
                  // ignore: deprecated_member_use
                  child: MaterialUiCompatibilityBridge(
                    child: WindowSizeScope(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          AppMessenger(child: child!),
                          // "Updating LecCheck…" from an update's Restart.
                          const UpdateClosingCover(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
