import 'package:material_ui/material_ui.dart';

import '../../app/adaptive.dart';
import '../../app/format.dart';
import '../../app/labels.dart';
import '../../app/theme/colors.dart';
import '../../app/theme/motion.dart';
import '../../app/widgets/mini_week.dart';
import '../../core/backup/timetable_import.dart';
import '../../core/icons/lec_icons.dart';
import '../../domain/local_date.dart';
import '../../domain/schedule_types.dart';
import '../../l10n/gen/app_localizations.dart';
import '../courses/meeting_summary.dart';

/// The chatbot's weekly meetings as a week, beside the user's own timetable.
/// Its classes drop in when it's first shown ([land]).
class DraftWeek extends StatefulWidget {
  const DraftWeek({super.key, required this.draft, required this.land});

  final TimetableDraft draft;
  final bool land;

  @override
  State<DraftWeek> createState() => _DraftWeekState();
}

class _DraftWeekState extends State<DraftWeek>
    with SingleTickerProviderStateMixin {
  late final _landing = AnimationController(
    vsync: this,
    duration: MiniWeek.landingTime(widget.draft.meetingCount),
    value: widget.land ? 0 : 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.of(context).reduced) {
      _landing.value = 1;
    } else if (_landing.value == 0) {
      _landing.forward();
    }
  }

  @override
  void dispose() {
    _landing.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final palette = coursePaletteSeeds.keys.toList();
    final blocks = [
      for (final (i, c) in draft.courses.indexed)
        for (final m in c.meetings)
          if (!m.oneTime &&
              m.weekday != null &&
              m.startMin != null &&
              m.endMin != null &&
              m.endMin! > m.startMin!)
            MiniWeekBlock(
              weekday: m.weekday!,
              startMin: m.startMin!,
              endMin: m.endMin!,
              colorKey: palette[i % palette.length],
              label: c.shortName.isNotEmpty ? c.shortName : c.name,
              faint: m.type == SessionType.reception,
            ),
    ];
    // The usual school days, and any other day a meeting needs.
    final usual = draft.weekStart == DateTime.monday
        ? {1, 2, 3, 4, 5}
        : {7, 1, 2, 3, 4};
    final used = {...usual, for (final b in blocks) b.weekday};
    final days = [for (var i = 0; i < 7; i++) (draft.weekStart - 1 + i) % 7 + 1]
        .where(used.contains)
        .toList();
    return MiniWeek(days: days, blocks: blocks, landing: _landing);
  }
}

/// What the chatbot's file adds, with fields for whatever it left out.
class TimetableCheck extends StatefulWidget {
  const TimetableCheck({
    super.key,
    required this.draft,
    required this.asked,
    required this.missingCodes,
    required this.missingWeeks,
    required this.holidays,
    required this.onHolidays,
    required this.saving,
    required this.onChanged,
    required this.onAdd,
  });

  final TimetableDraft draft;

  /// Every field asked for so far, as (kind, course, meeting): the page's,
  /// added to here. A field stays once shown: one that went away as soon as
  /// it was filled took the keyboard with it, and the next letters landed in
  /// the reply.
  final Set<(TimetableGapKind, int?, int?)> asked;

  /// Courses the chatbot wrote without a number, kept for the same reason.
  final List<int> missingCodes;

  /// Meetings held every other week, as (course, meeting), when the chatbot
  /// didn't write which week they start in.
  final List<(int, int)> missingWeeks;
  final bool holidays;
  final ValueChanged<bool> onHolidays;
  final bool saving;
  final VoidCallback onChanged;
  final VoidCallback onAdd;

  @override
  State<TimetableCheck> createState() => _TimetableCheckState();
}

class _TimetableCheckState extends State<TimetableCheck> {
  Set<(TimetableGapKind, int?, int?)> get _asked => widget.asked;

  @override
  void initState() {
    super.initState();
    _note();
  }

  /// Adds what's missing now: changing the semester's dates can put a
  /// one-time meeting outside them.
  void _note() => _asked.addAll([
    for (final g in widget.draft.gaps) (g.kind, g.course, g.meeting),
  ]);

  void _changed() {
    _note();
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final fmt = Fmt.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final draft = widget.draft;
    final saving = widget.saving;
    final onAdd = widget.onAdd;
    final onChanged = _changed;
    // What's still missing decides the errors and Add; what was asked
    // decides the fields.
    final gaps = draft.gaps;
    final kinds = {for (final a in _asked) a.$1};
    final start = draft.start;
    final end = draft.end;
    final missingCodes = widget.missingCodes;
    // A new semester's name is always a field (at the top), whether the
    // chatbot wrote one or not; the rest is asked only when missing.
    final newSemester = draft.into == null;
    final askedBelow = {
      for (final a in _asked)
        if (a.$1 != TimetableGapKind.semesterName) a,
    };

    // Meetings with something to fill in, each once, in order.
    final meetings = <(int, int)>{
      for (final a in _asked)
        if ((a.$2, a.$3) case (final course?, final meeting?))
          (course, meeting),
    }.toList()..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
    final nameless = [
      for (final a in _asked)
        if (a.$1 == TimetableGapKind.courseName) a.$2!,
    ]..sort();
    // Before the semester's dates are known, meetings are described as if in
    // one that never ends.
    final semester =
        draft.semester ??
        SemesterInfo(
          id: '',
          name: '',
          start: LocalDate(2000, 1, 1),
          end: LocalDate(2100, 1, 1),
          weekStart: draft.weekStart,
        );
    String named((int, int) m) => [
      if (draft.courses[m.$1].name.trim() case final name when name.isNotEmpty)
        isolated(name),
      draft.courses[m.$1].meetings[m.$2].type.label(l),
    ].join(' · ');
    Set<TimetableGapKind> kindsOf((int, int) m) => {
      for (final a in _asked)
        if (a.$2 == m.$1 && a.$3 == m.$2) a.$1,
    };
    bool stillMissing((int, int) m, TimetableGapKind kind) => gaps.any(
      (g) => g.kind == kind && g.course == m.$1 && g.meeting == m.$2,
    );

    Future<void> chooseDate(
      LocalDate? current,
      void Function(LocalDate) set,
    ) async {
      final picked = await pickDate(
        context,
        current ?? draft.start ?? LocalDate.today(),
      );
      if (picked == null) return;
      set(picked);
      onChanged();
    }

    Future<void> chooseTime(int? current, void Function(int) set) async {
      final picked = await pickTime(context, current ?? 10 * 60);
      if (picked == null) return;
      set(picked);
      onChanged();
    }

    Widget field(
      String label,
      String value,
      VoidCallback onTap, {
      String? error,
    }) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            errorText: error,
            suffixIcon: const Icon(LecIcons.chevronEnd),
          ),
          child: Text(value.isEmpty ? l.timetableChoose : value),
        ),
      ),
    );

    // The semester's visible weekdays in its order, for the day menu.
    final weekdays = [
      for (var i = 0; i < 7; i++) (draft.weekStart - 1 + i) % 7 + 1,
    ];
    String dayName(int weekday) =>
        fmt.weekdayName(_aWeek.addDays((weekday - _aWeek.weekday) % 7));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (newSemester)
              TextFormField(
                key: const ValueKey('timetable-semester-name'),
                initialValue: draft.semesterName,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l.semesterName,
                  errorText: draft.semesterName.trim().isEmpty
                      ? l.semesterNameRequired
                      : null,
                ),
                onChanged: (v) {
                  draft.semesterName = v;
                  onChanged();
                },
              )
            else
              Text(draft.semesterName, style: theme.textTheme.titleMedium),
            if (start != null &&
                end != null &&
                !kinds.contains(TimetableGapKind.semesterEnd))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('${fmt.dayMonth(start)} – ${fmt.dayMonth(end)}'),
              ),
            const SizedBox(height: 8),
            for (final (i, c) in draft.courses.indexed)
              _CourseTile(
                key: PageStorageKey('timetable-course$i'),
                course: c,
                index: i,
                semester: semester,
              ),
            if (askedBelow.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(l.timetableMissingTitle, style: theme.textTheme.titleSmall),
              Text(l.timetableMissingBody, style: muted),
              if (kinds.contains(TimetableGapKind.semesterStart) ||
                  kinds.contains(TimetableGapKind.semesterEnd)) ...[
                field(
                  l.startDate,
                  start == null ? '' : fmt.dayMonth(start),
                  () => chooseDate(start, (d) => draft.start = d),
                ),
                field(
                  l.endDate,
                  end == null ? '' : fmt.dayMonth(end),
                  () => chooseDate(end, (d) => draft.end = d),
                  error: end != null && start != null && end.isBefore(start)
                      ? l.timetableEndsBeforeStart
                      : null,
                ),
              ],
              for (final i in nameless)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: TextFormField(
                    key: ValueKey('name$i'),
                    initialValue: draft.courses[i].name,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: l.courseName,
                      // Which one: by when it's held.
                      helperText: draft.courses[i].meetings
                          .map((m) => m.rule(semester))
                          .nonNulls
                          .map(
                            (m) =>
                                '${meetingTitle(m, l, fmt)} '
                                '${fmt.timeRange(m.startMin, m.endMin)}',
                          )
                          .firstOrNull,
                      helperMaxLines: 2,
                    ),
                    onChanged: (v) {
                      draft.courses[i].name = v;
                      onChanged();
                    },
                  ),
                ),
              for (final m in meetings) ...[
                const SizedBox(height: 12),
                Builder(
                  builder: (context) {
                    final meeting = draft.courses[m.$1].meetings[m.$2];
                    final need = kindsOf(m);
                    final date = meeting.date;
                    final from = meeting.startMin;
                    final to = meeting.endMin;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(named(m), style: theme.textTheme.labelLarge),
                        if (need.contains(TimetableGapKind.meetingDay))
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: DropdownButtonFormField<int>(
                              initialValue: meeting.weekday,
                              decoration: InputDecoration(labelText: l.weekday),
                              items: [
                                for (final d in weekdays)
                                  DropdownMenuItem(
                                    value: d,
                                    child: Text(dayName(d)),
                                  ),
                              ],
                              onChanged: (d) {
                                meeting.weekday = d;
                                onChanged();
                              },
                            ),
                          ),
                        if (need.contains(TimetableGapKind.meetingDate))
                          field(
                            l.date,
                            date == null ? '' : fmt.weekdayDayMonth(date),
                            () => chooseDate(date, (d) => meeting.date = d),
                            error:
                                date != null &&
                                    stillMissing(
                                      m,
                                      TimetableGapKind.meetingDate,
                                    )
                                ? l.timetableOutsideSemester
                                : null,
                          ),
                        if (need.contains(TimetableGapKind.meetingStart) ||
                            need.contains(TimetableGapKind.meetingEnd)) ...[
                          field(
                            l.startTime,
                            from == null ? '' : fmt.time(from),
                            () => chooseTime(from, (t) => meeting.startMin = t),
                          ),
                          field(
                            l.endTime,
                            to == null ? '' : fmt.time(to),
                            // An hour after the start, as a first guess.
                            () => chooseTime(to ?? (from ?? 9 * 60) + 60, (t) {
                              meeting.endMin = t;
                            }),
                            error: from != null && to != null && to <= from
                                ? l.timetableEndsBeforeStart
                                : null,
                          ),
                        ],
                        if (need.contains(TimetableGapKind.meetingFirst))
                          field(
                            l.timetableFirstClass,
                            switch (meeting.firstDate) {
                              final d? => fmt.weekdayDayMonth(d),
                              null => '',
                            },
                            () => chooseDate(
                              meeting.firstDate,
                              (d) => meeting.firstDate = d,
                            ),
                            error:
                                stillMissing(m, TimetableGapKind.meetingFirst)
                                ? l.timetableOutsideSemester
                                : null,
                          ),
                        if (need.contains(TimetableGapKind.meetingLast))
                          field(
                            l.timetableLastClass,
                            switch (meeting.lastDate) {
                              final d? => fmt.weekdayDayMonth(d),
                              null => '',
                            },
                            () => chooseDate(
                              meeting.lastDate,
                              (d) => meeting.lastDate = d,
                            ),
                            error:
                                !stillMissing(m, TimetableGapKind.meetingLast)
                                ? null
                                : start != null &&
                                      meeting.lastDate!.isBefore(start)
                                ? l.timetableOutsideSemester
                                : l.timetableEndsBeforeStart,
                          ),
                      ],
                    );
                  },
                ),
              ],
            ],
            if (widget.missingWeeks.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(l.timetableWeeksTitle, style: theme.textTheme.titleSmall),
              Text(l.timetableWeeksBody, style: muted),
              for (final m in widget.missingWeeks)
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: DropdownButtonFormField<int>(
                    key: ValueKey('weeks$m'),
                    initialValue:
                        draft.courses[m.$1].meetings[m.$2].firstWeek ?? 1,
                    decoration: InputDecoration(labelText: named(m)),
                    isExpanded: true,
                    items: [
                      for (final week in const [1, 2])
                        DropdownMenuItem(
                          value: week,
                          child: Text(l.everyOtherWeekFrom(week)),
                        ),
                    ],
                    onChanged: (week) {
                      draft.courses[m.$1].meetings[m.$2].firstWeek = week;
                      onChanged();
                    },
                  ),
                ),
            ],
            if (missingCodes.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(l.timetableCodesTitle, style: theme.textTheme.titleSmall),
              Text(l.timetableCodesBody, style: muted),
              for (final i in missingCodes)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: TextFormField(
                    key: ValueKey('code$i'),
                    initialValue: draft.courses[i].code,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: draft.courses[i].name,
                      hintText: l.courseCode,
                    ),
                    onChanged: (v) => draft.courses[i].code = v,
                  ),
                ),
            ],
            if (draft.daysOff.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(l.timetableDaysOffTitle, style: theme.textTheme.titleSmall),
              Text(l.timetableDaysOffBody, style: muted),
              for (final d in draft.daysOff)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(d.name.isEmpty ? l.markNoClassDay : d.name),
                  subtitle: Text(
                    d.start == d.end
                        ? fmt.weekdayDayMonth(d.start)
                        : '${fmt.dayMonth(d.start)} – ${fmt.dayMonth(d.end)}',
                  ),
                  value: d.included,
                  onChanged: (on) {
                    d.included = on ?? true;
                    onChanged();
                  },
                ),
            ],
            if (newSemester) ...[
              const SizedBox(height: 8),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(l.semesterHolidays),
                subtitle: Text(l.semesterHolidaysSubtitle),
                value: widget.holidays,
                onChanged: widget.onHolidays,
              ),
            ],
            const SizedBox(height: 12),
            Text(
              draft.into == null
                  ? l.timetableAddsSemester
                  : l.timetableAddsToSemester(draft.into!.name),
              style: muted,
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: saving || gaps.isNotEmpty ? null : onAdd,
              child: Text(
                draft.into == null ? l.timetableAdd : l.timetableAddCourses,
              ),
            ),
            if (gaps.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(l.timetableFillIn, style: muted),
              ),
          ],
        ),
      ),
    );
  }
}

/// A course as the chatbot wrote it: its color in the week above and how
/// many meetings, and everything else when it's opened.
class _CourseTile extends StatelessWidget {
  const _CourseTile({
    super.key,
    required this.course,
    required this.index,
    required this.semester,
  });

  final CourseDraft course;
  final int index;
  final SemesterInfo semester;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final fmt = Fmt.of(context);
    final theme = Theme.of(context);
    final palette = coursePaletteSeeds.keys.toList();
    Widget line(IconData icon, String text, [String details = '']) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: theme.textTheme.bodyMedium),
                if (details.isNotEmpty)
                  Text(
                    details,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    final name = course.name.trim();
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 12),
      shape: const Border(),
      collapsedShape: const Border(),
      leading: CircleAvatar(
        radius: 8,
        backgroundColor: CourseColors.of(context)
            .tone(palette[index % palette.length])
            .accent,
      ),
      title: Text(name.isEmpty ? l.timetableSeeBelow : name),
      subtitle: Text(l.timetableMeetings(course.meetings.length)),
      children: [
        for (final m in course.meetings)
          if (m.rule(semester) case final rule?)
            line(
              m.type.icon,
              meetingTitle(rule, l, fmt),
              [
                meetingDetails(rule, semester, l, fmt),
                if (m.notRecorded) l.meetingNotRecorded,
                if (m.link.isNotEmpty) isolated(m.link),
              ].join('\n'),
            )
          else
            line(m.type.icon, m.type.label(l), l.timetableSeeBelow),
        if (course.code.isNotEmpty) line(LecIcons.numbers, course.code),
        for (final p in course.people)
          line(
            LecIcons.lecturer,
            p.name.isEmpty ? p.email : p.name,
            [
              p.role.label(l),
              if (p.name.isNotEmpty && p.email.isNotEmpty) isolated(p.email),
            ].join(' · '),
          ),
        if (course.website.isNotEmpty)
          line(LecIcons.link, l.courseWebsite, isolated(course.website)),
        for (final a in course.attendance)
          line(
            LecIcons.target,
            '${l.requirementsSection}: '
            '${a.minPercent}% · ${a.type?.label(l) ?? l.allTypes}',
            a.recordingsCount ? l.recordingsCount : '',
          ),
      ],
    );
  }
}

/// A known Sunday, to name weekdays.
final _aWeek = LocalDate(2026, 11, 15);
