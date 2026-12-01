import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/theme/colors.dart';
import '../../core/icons/lec_icons.dart';

/// One meeting in a [MiniWeek].
class MiniWeekBlock {
  const MiniWeekBlock({
    required this.weekday,
    required this.startMin,
    required this.endMin,
    required this.colorKey,
    this.label = '',
    this.faint = false,
  });

  final int weekday;
  final int startMin;
  final int endMin;
  final String colorKey;
  final String label;

  /// Drawn lighter: office hours, which aren't classes.
  final bool faint;
}

/// A small, read-only week: the chatbot's timetable to compare with the
/// user's own, or (without labels) a picture of one.
class MiniWeek extends StatelessWidget {
  const MiniWeek({
    super.key,
    required this.days,
    required this.blocks,
    this.hourHeight = 26,
    this.labels = true,
  });

  /// ISO weekdays, in the order shown.
  final List<int> days;
  final List<MiniWeekBlock> blocks;
  final double hourHeight;

  /// Day names, hours and course names; a picture has none.
  final bool labels;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = CourseColors.of(context);
    final fmt = labels ? Fmt.of(context) : null;
    final first = blocks.isEmpty
        ? 8 * 60
        : blocks.map((b) => b.startMin).reduce(math.min) ~/ 60 * 60;
    final lastEnd = blocks.isEmpty
        ? 12 * 60
        : blocks.map((b) => b.endMin).reduce(math.max);
    final last = math.max(first + 4 * 60, (lastEnd + 59) ~/ 60 * 60);
    final hours = (last - first) ~/ 60;
    final gutter = labels ? 44.0 : 0.0;
    final header = labels ? 22.0 : 0.0;
    final small = theme.textTheme.labelSmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final column = (constraints.maxWidth - gutter) / days.length;
        double y(int minutes) => header + (minutes - first) / 60 * hourHeight;
        return SizedBox(
          height: header + hours * hourHeight,
          child: Stack(
            children: [
              for (var h = 0; h <= hours; h++)
                PositionedDirectional(
                  start: gutter,
                  end: 0,
                  top: y(first + h * 60),
                  child: Divider(
                    height: 1,
                    thickness: 1,
                    color: scheme.outlineVariant.withValues(alpha: 0.6),
                  ),
                ),
              if (fmt != null) ...[
                for (var h = 0; h < hours; h += hours > 6 ? 2 : 1)
                  PositionedDirectional(
                    start: 0,
                    width: gutter - 4,
                    top: y(first + h * 60) - 7,
                    child: Text(
                      fmt.hourLabel(first ~/ 60 + h),
                      style: small?.copyWith(fontSize: 10),
                      maxLines: 1,
                      overflow: TextOverflow.fade,
                      softWrap: false,
                    ),
                  ),
                for (final (i, d) in days.indexed)
                  PositionedDirectional(
                    start: gutter + i * column,
                    width: column,
                    top: 0,
                    child: Text(
                      fmt.isoWeekdayShort(d),
                      textAlign: TextAlign.center,
                      style: small,
                    ),
                  ),
              ],
              for (final b in blocks)
                if (days.contains(b.weekday))
                  PositionedDirectional(
                    start: gutter + days.indexOf(b.weekday) * column + 1.5,
                    width: column - 3,
                    top: y(b.startMin) + 1,
                    height: math.max(
                      hourHeight < 10 ? 3 : 8,
                      y(b.endMin) - y(b.startMin) - 2,
                    ),
                    child: _Block(
                      block: b,
                      tone: colors.tone(b.colorKey),
                      tiny: hourHeight < 10,
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.block, required this.tone, this.tiny = false});

  final MiniWeekBlock block;
  final ToneSet tone;

  /// In a thumbnail: plain, since a rounded block with an edge is a dot.
  final bool tiny;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: tiny
            ? tone.accent.withValues(alpha: 0.7)
            : block.faint
            ? tone.container.withValues(alpha: 0.45)
            : tone.container,
        borderRadius: BorderRadius.circular(tiny ? 1.5 : 6),
        border: tiny
            ? null
            : BorderDirectional(
                start: BorderSide(color: tone.accent, width: 3),
              ),
      ),
      padding: const EdgeInsetsDirectional.fromSTEB(4, 2, 2, 2),
      child: block.label.isEmpty
          ? null
          : Text(
              block.label,
              overflow: TextOverflow.fade,
              style: theme.textTheme.labelSmall?.copyWith(
                color: tone.onContainer,
                fontSize: 10,
                height: 1.15,
              ),
            ),
    );
  }
}

/// A made-up week, for the pictures.
const _sampleDays = [7, 1, 2, 3, 4];
const _sample = [
  MiniWeekBlock(weekday: 7, startMin: 600, endMin: 720, colorKey: 'ocean'),
  MiniWeekBlock(weekday: 7, startMin: 840, endMin: 930, colorKey: 'teal'),
  MiniWeekBlock(weekday: 1, startMin: 720, endMin: 840, colorKey: 'sun'),
  MiniWeekBlock(weekday: 2, startMin: 630, endMin: 750, colorKey: 'grape'),
  MiniWeekBlock(weekday: 2, startMin: 840, endMin: 930, colorKey: 'ocean'),
  MiniWeekBlock(weekday: 3, startMin: 540, endMin: 660, colorKey: 'teal'),
  MiniWeekBlock(weekday: 4, startMin: 600, endMin: 720, colorKey: 'mint'),
  MiniWeekBlock(weekday: 4, startMin: 960, endMin: 1020, colorKey: 'grape'),
];

/// A screenshot of a timetable, as a picture: a phone screen with a week.
class TimetableSketch extends StatelessWidget {
  const TimetableSketch({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Container(
        width: 200,
        padding: const EdgeInsets.fromLTRB(10, 14, 10, 14),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: scheme.outline, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Bar(width: 70, color: scheme.onSurface.withValues(alpha: 0.25)),
            const SizedBox(height: 10),
            const MiniWeek(
              days: _sampleDays,
              blocks: _sample,
              hourHeight: 14,
              labels: false,
            ),
          ],
        ),
      ),
    );
  }
}

/// A chat with a chatbot, as a picture: the user's message with the
/// instructions and a screenshot, and its answer, a file. [copy] points at
/// the answer's Copy button.
class ChatSketch extends StatelessWidget {
  const ChatSketch({super.key, this.copy = false});

  final bool copy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final mine = scheme.onPrimaryContainer.withValues(alpha: 0.3);
    final theirs = scheme.onSurface.withValues(alpha: 0.2);
    final code = theme.textTheme.titleSmall?.copyWith(
      color: scheme.primary,
      height: 1,
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The user's message: the instructions and the picture.
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Container(
                width: 210,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: const BorderRadiusDirectional.only(
                    topStart: Radius.circular(18),
                    topEnd: Radius.circular(18),
                    bottomStart: Radius.circular(18),
                    bottomEnd: Radius.circular(4),
                  ).resolve(Directionality.of(context)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 64,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const MiniWeek(
                        days: _sampleDays,
                        blocks: _sample,
                        hourHeight: 5,
                        labels: false,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _Bar(width: 110, color: mine),
                          _Bar(width: 90, color: mine),
                          _Bar(width: 100, color: mine),
                          _Bar(width: 60, color: mine),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Its answer: a file.
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Container(
                width: 230,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: const BorderRadiusDirectional.only(
                    topStart: Radius.circular(18),
                    topEnd: Radius.circular(18),
                    bottomStart: Radius.circular(4),
                    bottomEnd: Radius.circular(18),
                  ).resolve(Directionality.of(context)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Bar(width: 120, color: theirs),
                    const SizedBox(height: 4),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      // A file, in any language: braces around lines.
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('{', style: code),
                            for (final w in const [120.0, 90.0, 140.0, 70.0])
                              Padding(
                                padding: const EdgeInsets.only(left: 14),
                                child: _Bar(width: w, color: theirs),
                              ),
                            Text('}', style: code),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: copy ? scheme.primary : null,
                ),
                child: Icon(
                  LecIcons.copy,
                  size: 18,
                  color: copy ? scheme.onPrimary : scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A line of text, as a picture.
class _Bar extends StatelessWidget {
  const _Bar({required this.width, required this.color});

  final double width;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: 7,
    margin: const EdgeInsets.symmetric(vertical: 3),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(4),
    ),
  );
}
