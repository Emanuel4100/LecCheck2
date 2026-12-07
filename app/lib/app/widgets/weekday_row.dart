import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../week_direction.dart';

/// The days of a week as one row of round buttons, filled when selected:
/// the days a semester shows, a meeting's days, the course builder's. Each
/// shows the day's letter; its full name is the tooltip and what screen
/// readers say.
class WeekdayRow extends StatelessWidget {
  const WeekdayRow({
    super.key,
    required this.days,
    required this.selected,
    required this.onToggle,
  });

  /// ISO weekdays (1 = Monday … 7 = Sunday), in the order shown.
  final List<int> days;
  final Set<int> selected;

  /// [day] was tapped: [on] is whether it wasn't selected before.
  final void Function(int day, bool on) onToggle;

  static const _gap = 6.0;

  @override
  Widget build(BuildContext context) {
    final fmt = Fmt.of(context);
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme.labelLarge;
    // In the order Week's days run (Settings → Appearance).
    return WeekDirectionality(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final room = constraints.maxWidth.isFinite
              ? (constraints.maxWidth - _gap * (days.length - 1)) / days.length
              : 44.0;
          final size = room.clamp(30.0, 44.0);
          return Row(
            children: [
              for (final (i, day) in days.indexed) ...[
                if (i > 0) const SizedBox(width: _gap),
                _Day(
                  key: ValueKey('weekday-$day'),
                  size: size,
                  letter: fmt.isoWeekdayNarrow(day),
                  name: fmt.isoWeekdayName(day),
                  on: selected.contains(day),
                  colors: colors,
                  style: text,
                  onTap: () => onToggle(day, !selected.contains(day)),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({
    super.key,
    required this.size,
    required this.letter,
    required this.name,
    required this.on,
    required this.colors,
    required this.style,
    required this.onTap,
  });

  final double size;
  final String letter;
  final String name;
  final bool on;
  final ColorScheme colors;
  final TextStyle? style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: on,
      label: name,
      excludeSemantics: true,
      child: Tooltip(
        message: name,
        child: Material(
          color: on ? colors.primary : Colors.transparent,
          shape: CircleBorder(
            side: on
                ? BorderSide.none
                : BorderSide(color: colors.outline, width: 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox.square(
              dimension: size,
              child: Center(
                child: Text(
                  letter,
                  style: style?.copyWith(
                    color: on ? colors.onPrimary : colors.onSurface,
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
