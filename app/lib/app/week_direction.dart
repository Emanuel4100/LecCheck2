import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'providers.dart';

/// Which way Week's days run (Settings → Appearance, on this device):
/// with the language, or left to right / right to left whatever it is.
/// Week's hours sit on the side the week starts from; text inside it keeps
/// the language's direction.
enum WeekDirection { auto, ltr, rtl }

class WeekDirectionController extends Notifier<WeekDirection> {
  static const _key = 'week.direction';

  @override
  WeekDirection build() {
    final name = ref.read(sharedPrefsProvider).getString(_key);
    return WeekDirection.values.firstWhere(
      (d) => d.name == name,
      orElse: () => WeekDirection.auto,
    );
  }

  void set(WeekDirection direction) {
    final prefs = ref.read(sharedPrefsProvider);
    if (direction == WeekDirection.auto) {
      prefs.remove(_key);
    } else {
      prefs.setString(_key, direction.name);
    }
    state = direction;
  }
}

final weekDirectionProvider =
    NotifierProvider<WeekDirectionController, WeekDirection>(
      WeekDirectionController.new,
    );

/// The language's direction, also inside a week that runs the other way.
TextDirection languageDirectionOf(BuildContext context) =>
    WidgetsLocalizations.of(context).textDirection;

/// The direction Week's days run in for [setting] (from
/// [weekDirectionProvider]: watched in a build, read in a callback).
TextDirection weekTextDirection(WeekDirection setting, BuildContext context) =>
    switch (setting) {
      WeekDirection.auto => languageDirectionOf(context),
      WeekDirection.ltr => TextDirection.ltr,
      WeekDirection.rtl => TextDirection.rtl,
    };

/// [child] laid out the way Week's days run: Week's grid, its arrows, the
/// sidebar's month and the rows of day buttons.
class WeekDirectionality extends ConsumerWidget {
  const WeekDirectionality({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Directionality(
    textDirection: weekTextDirection(ref.watch(weekDirectionProvider), context),
    child: child,
  );
}

/// [child] back in the language's direction inside a [WeekDirectionality]:
/// a class's name, its stripe and icons read as the language does.
class InLanguageDirection extends StatelessWidget {
  const InLanguageDirection({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Directionality(textDirection: languageDirectionOf(context), child: child);
}
