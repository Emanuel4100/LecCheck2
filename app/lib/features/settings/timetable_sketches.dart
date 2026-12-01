import 'package:material_ui/material_ui.dart';

import '../../app/widgets/mini_week.dart';
import '../../core/icons/lec_icons.dart';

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
