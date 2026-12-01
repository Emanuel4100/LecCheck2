import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme/colors.dart';
import '../../app/theme/motion.dart';
import '../../core/icons/lec_icons.dart';
import '../../domain/schedule_types.dart';
import '../../l10n/gen/app_localizations.dart';
import 'first_run.dart';

/// One short tip per screen, at its main action, the first time it's
/// there: instead of a tour up front. After a first setup on this version,
/// or after Settings → About → Show the tips again.
enum Tip { today, week, courses, stats }

class TipsController extends Notifier<Set<Tip>> {
  static const seenKey = 'tips.seen';

  /// Show the tips again, on a device set up before them.
  static const againKey = 'tips.again';

  @override
  Set<Tip> build() {
    final prefs = ref.read(sharedPrefsProvider);
    final on =
        (prefs.getBool(FirstRun.newKey) ?? false) ||
        (prefs.getBool(againKey) ?? false);
    if (!on) return const {};
    final seen = prefs.getStringList(seenKey) ?? const [];
    return {
      for (final tip in Tip.values)
        if (!seen.contains(tip.name)) tip,
    };
  }

  /// "Got it".
  void seen(Tip tip) {
    state = {...state}..remove(tip);
    final prefs = ref.read(sharedPrefsProvider);
    prefs.setStringList(seenKey, [...?prefs.getStringList(seenKey), tip.name]);
  }

  /// Settings → About: every tip once more.
  void again() {
    ref.read(sharedPrefsProvider)
      ..setBool(againKey, true)
      ..remove(seenKey);
    state = {...Tip.values};
  }
}

/// The tips still to show.
final tipsProvider = NotifierProvider<TipsController, Set<Tip>>(
  TipsController.new,
);

/// A tip in the page, by what it's about: the text, Got it, and maybe a
/// picture of the gesture. Nothing once seen.
class TipCard extends ConsumerWidget {
  const TipCard({
    super.key,
    required this.tip,
    required this.text,
    this.picture,
    this.pointsUp = false,
    this.margin = EdgeInsets.zero,
  });

  final Tip tip;
  final String text;
  final Widget? picture;

  /// About what's just above it (a notch at the top).
  final bool pointsUp;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(tipsProvider.select((t) => t.contains(tip)))) {
      return const SizedBox.shrink();
    }
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final card = Material(
      color: scheme.inverseSurface,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ?picture,
                if (picture == null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      LecIcons.info,
                      size: 20,
                      color: scheme.inversePrimary,
                    ),
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    text,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onInverseSurface,
                    ),
                  ),
                ),
              ],
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: scheme.inversePrimary,
                ),
                onPressed: () => ref.read(tipsProvider.notifier).seen(tip),
                child: Text(l.tipGotIt),
              ),
            ),
          ],
        ),
      ),
    );
    return Padding(
      padding: margin,
      child: pointsUp
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 28),
                  child: CustomPaint(
                    size: const Size(18, 9),
                    painter: _Notch(scheme.inverseSurface),
                  ),
                ),
                card,
              ],
            )
          : card,
    );
  }
}

class _Notch extends CustomPainter {
  const _Notch(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..close(),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_Notch old) => old.color != color;
}

/// A class swiped right to mark it attended, over and over (still when
/// animations are off).
class SwipeDemo extends StatefulWidget {
  const SwipeDemo({super.key});

  @override
  State<SwipeDemo> createState() => _SwipeDemoState();
}

class _SwipeDemoState extends State<SwipeDemo>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.of(context).reduced) {
      _controller
        ..stop()
        ..value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final attended = StatusColors.of(context)[AttendanceStatus.attended];
    const width = 56.0;
    return SizedBox(
      width: width,
      height: 34,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          children: [
            Positioned.fill(
              child: Container(
                color: attended.container,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.only(left: 4),
                child: Icon(
                  LecIcons.attended,
                  size: 18,
                  color: attended.accent,
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                // Out and back: rests, slides right, rests, comes back.
                final t = _controller.value;
                final out = Curves.easeInOut.transform(
                  t < 0.2
                      ? 0
                      : t < 0.5
                      ? (t - 0.2) / 0.3
                      : t < 0.8
                      ? 1
                      : 1 - (t - 0.8) / 0.2,
                );
                return Transform.translate(
                  offset: Offset(out * 26, 0),
                  child: child,
                );
              },
              child: Container(
                width: width,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  border: BorderDirectional(
                    start: BorderSide(color: scheme.primary, width: 3),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(6, 8, 10, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(height: 5, width: 30, color: scheme.outline),
                    Container(height: 5, width: 20, color: scheme.outline),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
