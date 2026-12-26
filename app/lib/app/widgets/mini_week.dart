import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/short_name.dart';
import '../format.dart';
import '../theme/colors.dart';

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
    this.landing,
  });

  /// ISO weekdays, in the order shown.
  final List<int> days;
  final List<MiniWeekBlock> blocks;
  final double hourHeight;

  /// Day names, hours and course names; a picture has none.
  final bool labels;

  /// Drops the blocks in one after another, day by day, as it runs from 0 to
  /// 1. Null: they're all there.
  final Animation<double>? landing;

  /// How long [landing] should take: a moment for each block, but never slow
  /// with many.
  static Duration landingTime(int blocks) =>
      Duration(milliseconds: math.min(500 + 110 * blocks, 2200));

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

    // Meetings at the same time go side by side, as in Week: each gets a
    // lane within its group of overlapping meetings.
    final lane = List.filled(blocks.length, 0);
    final lanes = List.filled(blocks.length, 1);
    for (final d in days) {
      final order = [
        for (var i = 0; i < blocks.length; i++)
          if (blocks[i].weekday == d) i,
      ]..sort((a, b) => blocks[a].startMin.compareTo(blocks[b].startMin));
      var group = <int>[];
      var ends = <int>[];
      var groupEnd = -1;
      void close() {
        for (final i in group) {
          lanes[i] = ends.length;
        }
        group = [];
        ends = [];
      }

      for (final i in order) {
        final b = blocks[i];
        if (group.isNotEmpty && b.startMin >= groupEnd) close();
        var at = ends.indexWhere((end) => end <= b.startMin);
        if (at == -1) {
          at = ends.length;
          ends.add(b.endMin);
        } else {
          ends[at] = b.endMin;
        }
        lane[i] = at;
        group.add(i);
        groupEnd = group.length == 1 ? b.endMin : math.max(groupEnd, b.endMin);
      }
      close();
    }

    // Each block's turn to land.
    final turn = List.filled(blocks.length, 0);
    final order = [for (var i = 0; i < blocks.length; i++) i]
      ..sort((a, b) {
        final byDay = days
            .indexOf(blocks[a].weekday)
            .compareTo(days.indexOf(blocks[b].weekday));
        return byDay != 0
            ? byDay
            : blocks[a].startMin.compareTo(blocks[b].startMin);
      });
    for (final (at, i) in order.indexed) {
      turn[i] = at;
    }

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
              for (final (i, b) in blocks.indexed)
                if (days.contains(b.weekday))
                  PositionedDirectional(
                    start:
                        gutter +
                        days.indexOf(b.weekday) * column +
                        lane[i] * column / lanes[i] +
                        1.5,
                    width: column / lanes[i] - 3,
                    top: y(b.startMin) + 1,
                    height: math.max(
                      hourHeight < 10 ? 3 : 8,
                      y(b.endMin) - y(b.startMin) - 2,
                    ),
                    child: _Landing(
                      landing: landing,
                      turn: turn[i],
                      of: blocks.length,
                      child: _Block(
                        block: b,
                        tone: colors.tone(b.colorKey),
                        tiny: hourHeight < 10,
                      ),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}

/// Drops [child] into its place on its [turn] of [of].
class _Landing extends StatelessWidget {
  const _Landing({
    required this.landing,
    required this.turn,
    required this.of,
    required this.child,
  });

  final Animation<double>? landing;
  final int turn;
  final int of;
  final Widget child;

  /// The part of the whole time one block takes.
  static const _share = 0.3;

  @override
  Widget build(BuildContext context) {
    final landing = this.landing;
    if (landing == null) return child;
    final from = of < 2 ? 0.0 : turn / (of - 1) * (1 - _share);
    return AnimatedBuilder(
      animation: landing,
      builder: (context, child) {
        final t = ((landing.value - from) / _share).clamp(0.0, 1.0);
        return Opacity(
          opacity: math.min(1, t * 2),
          child: Transform.translate(
            offset: Offset(0, -20 * (1 - Curves.easeOutBack.transform(t))),
            child: child,
          ),
        );
      },
      child: child,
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
          : LayoutBuilder(
              builder: (context, constraints) {
                final style = theme.textTheme.labelSmall!.copyWith(
                  color: tone.onContainer,
                  fontSize: 10,
                  height: 1.15,
                );
                final (text, fits) = _fitting(
                  block.label,
                  style,
                  constraints.maxWidth,
                  context,
                );
                // Nothing fits: one line, faded, rather than letters
                // broken onto the next lines.
                return Text(
                  text,
                  overflow: TextOverflow.fade,
                  softWrap: fits,
                  maxLines: fits ? null : 1,
                  style: style,
                );
              },
            ),
    );
  }

  /// [name], or the least shortened form of it whose words fit [width] (a
  /// word cut in two is hard to read), as Week does; else the shortest form,
  /// which doesn't fit.
  static (String, bool) _fitting(
    String name,
    TextStyle style,
    double width,
    BuildContext context,
  ) {
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    bool fits(String text) => text.split(RegExp(r'\s+')).every((word) {
      final painter = TextPainter(
        text: TextSpan(text: word, style: style),
        textDirection: direction,
        textScaler: scaler,
      )..layout();
      final fits = painter.width <= width;
      painter.dispose();
      return fits;
    });
    if (fits(name)) return (name, true);
    final shorter = autoShortNames(name);
    for (final text in shorter) {
      if (fits(text)) return (text, true);
    }
    return (shorter.lastOrNull ?? name, false);
  }
}
