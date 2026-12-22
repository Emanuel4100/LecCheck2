import 'package:material_ui/material_ui.dart';

import '../theme/motion.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.padding = const EdgeInsetsDirectional.fromSTEB(20, 24, 12, 8),
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final motion = AppMotion.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.6, end: 1),
              duration: motion.slow,
              curve: motion.spatial,
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Icon(
                  icon,
                  size: 40,
                  color: theme.colorScheme.onSecondaryContainer,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[const SizedBox(height: 24), action!],
          ],
        ),
      ),
    );
  }
}

/// Rounded vertical stripe in a course color.
class ColorBar extends StatelessWidget {
  const ColorBar({super.key, required this.color, this.height = 40});

  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    width: 5,
    height: height,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(3),
    ),
  );
}

/// Diagonal stripes over a canceled session, in its course color: the slot
/// is free, but you still see whose it was.
class CanceledStripes extends CustomPainter {
  const CanceledStripes(this.color);

  final Color color;

  static const _gap = 10.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5;
    canvas.clipRect(Offset.zero & size);
    // Lines from bottom-left to top-right, spaced along the bottom edge.
    for (var x = -size.height; x < size.width; x += _gap) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(CanceledStripes old) => old.color != color;
}

/// Width-based layout classes (Material window size classes). They decide the
/// layout; how the user interacts (touch, mouse, keyboard) is [AppIdiom].
enum WindowSize {
  compact,
  medium,
  expanded,
  large;

  /// The window's size class. Under [WindowSizeScope] (the whole app) the
  /// caller rebuilds only when the class changes, not on every pixel of a
  /// desktop window resize.
  static WindowSize of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_WindowSizeClass>()?.size ??
      fromWidth(MediaQuery.sizeOf(context).width);

  static WindowSize fromWidth(double width) {
    if (width < 600) return compact;
    if (width < 840) return medium;
    if (width < 1200) return expanded;
    return large;
  }

  /// Room for side-by-side panes (840 dp and up).
  bool get isWide => index >= expanded.index;
}

/// Gives [WindowSize.of] to everything below it. Only this widget follows
/// the window's exact width; the widgets that ask for the size class rebuild
/// when it changes.
class WindowSizeScope extends StatelessWidget {
  const WindowSizeScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => _WindowSizeClass(
    size: WindowSize.fromWidth(MediaQuery.sizeOf(context).width),
    child: child,
  );
}

class _WindowSizeClass extends InheritedWidget {
  const _WindowSizeClass({required this.size, required super.child});

  final WindowSize size;

  @override
  bool updateShouldNotify(_WindowSizeClass oldWidget) => oldWidget.size != size;
}

/// Centers a sliver at most [maxWidth] wide in whatever width it gets.
class SliverCentered extends StatelessWidget {
  const SliverCentered({
    super.key,
    required this.maxWidth,
    required this.sliver,
  });

  final double maxWidth;
  final Widget sliver;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final side = (constraints.crossAxisExtent - maxWidth) / 2;
      return SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: side > 0 ? side : 0),
        sliver: sliver,
      );
    },
  );
}

/// Box version of [SliverCentered].
class Centered extends StatelessWidget {
  const Centered({super.key, required this.maxWidth, required this.child});

  final double maxWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}

/// Notes hold at most this many characters: one synced change may carry
/// 32 KB, and a longer note would be refused by the server every time.
const notesMaxLength = 10000;

/// A class's subject is one line.
const subjectMaxLength = 120;

/// The character count of a notes or subject field, shown only near its
/// `maxLength`.
Widget? notesCounter(
  BuildContext context, {
  required int currentLength,
  required int? maxLength,
  required bool isFocused,
}) => currentLength < (maxLength ?? notesMaxLength) * 0.9
    ? null
    : Text('$currentLength / $maxLength');
