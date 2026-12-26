import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/adaptive.dart';
import '../../app/format.dart';
import '../../app/providers.dart';
import '../../app/theme/colors.dart';
import '../../app/theme/motion.dart';
import '../../app/widgets/mini_week.dart';
import '../../app/widgets/weekday_row.dart';
import '../../core/db/schedule_repository.dart';
import '../../core/icons/lec_icons.dart';
import '../../domain/schedule_types.dart';
import '../../domain/semester_data.dart';
import '../../l10n/gen/app_localizations.dart';
import '../onboarding/first_run.dart';
import 'course_actions.dart';

/// Add course, and "Add them myself" after the semester form: a course at a
/// time, one plain question per screen, with the week filling in below.
/// Each course is saved when its last step is done, like one from the course
/// editor; its other details (color, contacts, requirement…) are in the
/// editor, a tap away once it's added.
class CourseBuilderPage extends ConsumerStatefulWidget {
  const CourseBuilderPage({super.key});

  @override
  ConsumerState<CourseBuilderPage> createState() => _CourseBuilderPageState();
}

enum _Step { name, code, lectures, practices, labs, done }

/// The meeting types asked about, a step each.
const _typeSteps = {
  _Step.lectures: SessionType.lecture,
  _Step.practices: SessionType.practice,
  _Step.labs: SessionType.lab,
};

/// One time a course meets: on one or more days, the same hours.
class _Slot {
  final days = <int>{};
  int? start;
  int? end;
  bool everyOtherWeek = false;
  final room = TextEditingController();

  /// Its card, to scroll to.
  final card = GlobalKey();

  /// Next was pressed with this half filled in: its card says what's missing.
  bool showMissing = false;

  bool get complete =>
      days.isNotEmpty && start != null && end != null && end! > start!;

  /// Nothing in it yet: skipped, as if it weren't there.
  bool get untouched =>
      days.isEmpty &&
      start == null &&
      end == null &&
      !everyOtherWeek &&
      room.text.trim().isEmpty;
}

class _CourseBuilderPageState extends ConsumerState<CourseBuilderPage> {
  final _name = TextEditingController();
  final _code = TextEditingController();
  var _step = _Step.name;
  final _slots = <SessionType, List<_Slot>>{};
  bool _saving = false;

  /// Courses added here so far, for "Course 2".
  int _added = 0;
  String _lastName = '';
  String? _lastId;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    for (final s in _slots.values.expand((s) => s)) {
      s.room.dispose();
    }
    super.dispose();
  }

  /// A new course: a lecture time to fill in, no practice or lab yet.
  void _reset() {
    for (final s in _slots.values.expand((s) => s)) {
      s.room.dispose();
    }
    _name.clear();
    _code.clear();
    _slots
      ..clear()
      ..[SessionType.lecture] = [_Slot()]
      ..[SessionType.practice] = []
      ..[SessionType.lab] = [];
  }

  void _go(_Step step) => setState(() => _step = step);

  /// The course's color: the first one no course in the semester has yet,
  /// as the editor does.
  String _colorKey(List<CourseInfo> courses) {
    final used = {for (final c in courses) c.colorKey};
    return coursePaletteSeeds.keys.firstWhere(
      (k) => !used.contains(k),
      orElse: () => coursePaletteSeeds.keys.first,
    );
  }

  Future<void> _save() async {
    final data = ref.read(semesterDataProvider).value;
    if (data == null) return;
    setState(() => _saving = true);
    final id = ScheduleRepository.newId();
    final meetings = [
      for (final MapEntry(key: type, value: slots) in _slots.entries)
        for (final slot in slots)
          if (slot.complete)
            for (final day in slot.days)
              MeetingRule(
                id: ScheduleRepository.newId(),
                courseId: id,
                type: type,
                kind: MeetingKind.weekly,
                weekday: day,
                startMin: slot.start!,
                endMin: slot.end!,
                location: slot.room.text.trim(),
                intervalWeeks: slot.everyOtherWeek ? 2 : 1,
              ),
    ];
    await ref
        .read(repositoryProvider)
        .saveCourse(
          CourseInfo(
            id: id,
            semesterId: data.semester.id,
            name: _name.text.trim(),
            code: _code.text.trim(),
            colorKey: _colorKey(data.courses),
            sortOrder: data.courses.length,
          ),
          meetings: meetings,
          requirements: const [],
        );
    // Its classes that already happened are asked about on Home.
    ref.read(pastClassesProvider.notifier).ask(data.semester.id, [id]);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _added++;
      _lastName = _name.text.trim();
      _lastId = id;
      _reset();
      _step = _Step.done;
    });
  }

  void _another() => _go(_Step.name);

  /// Some of a course is filled in but not saved yet.
  bool get _unsaved => _step != _Step.done && _name.text.trim().isNotEmpty;

  bool get _hasMeetings =>
      _slots.values.expand((s) => s).any((s) => s.complete);

  /// The last step's Add course: asks first when the course has no
  /// meetings, which would show it nowhere.
  Future<void> _next() async {
    if (_saving || _pointOutMissing()) return;
    if (_step != _Step.labs) return _go(_Step.values[_step.index + 1]);
    if (!_hasMeetings) {
      final save = await confirmNoMeetings(context, _name.text.trim());
      if (save == null || !mounted) return;
      if (!save) {
        // Add a meeting: back to the lectures, with a time to fill in.
        setState(() {
          final lectures = _slots[SessionType.lecture]!;
          if (lectures.isEmpty) lectures.add(_Slot());
          _step = _Step.lectures;
        });
        return;
      }
    }
    await _save();
  }

  /// Whether this step has a time that's half filled in. Those cards then say
  /// what's missing, and the first one scrolls into view.
  bool _pointOutMissing() {
    final missing = [
      for (final s in _slots[_typeSteps[_step]] ?? const <_Slot>[])
        if (!s.complete && !s.untouched) s,
    ];
    if (missing.isEmpty) return false;
    setState(() {
      for (final s in missing) {
        s.showMissing = true;
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final card = missing.first.card.currentContext;
      if (card == null || !card.mounted) return;
      Scrollable.ensureVisible(
        card,
        alignment: 0.1,
        duration: AppMotion.of(card).medium,
        curve: Curves.easeOutCubic,
      );
    });
    return true;
  }

  /// ✕, or Back on the first step: asks before dropping a course that
  /// isn't saved yet; the ones added stay.
  Future<void> _close() async {
    if (_unsaved) {
      final l = AppLocalizations.of(context);
      final discard = await showChoiceDialog<bool>(
        context,
        title: l.discardChangesTitle,
        body: l.discardChangesBody,
        choices: [
          DialogChoice(l.discard, true, destructive: true),
          DialogChoice(l.keepEditing, false, primary: true),
        ],
      );
      if (discard != true || !mounted) return;
    }
    _finish();
  }

  /// From Add course: back where it was opened. After a new semester's
  /// form, which it replaced: Home.
  void _finish() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/today');
    }
  }

  void _back() {
    final at = _step.index;
    if (_step == _Step.name) return unawaited(_close());
    if (_step == _Step.done) return _finish();
    _go(_Step.values[at - 1]);
  }

  Future<void> _chooseTime(_Slot slot, {required bool start}) async {
    final initial = start
        ? slot.start ?? 10 * 60
        : slot.end ?? (slot.start ?? 10 * 60) + 90;
    final picked = await pickTime(context, initial);
    if (picked == null) return;
    setState(() {
      if (start) {
        // Keeps the length when the start moves.
        final length = slot.start != null && slot.end != null
            ? slot.end! - slot.start!
            : null;
        slot.start = picked;
        if (length != null && length > 0) {
          slot.end = (picked + length).clamp(0, 24 * 60 - 1);
        }
      } else {
        slot.end = picked;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final data = ref.watch(semesterDataProvider).value;
    final semester = data?.semester;
    final type = _typeSteps[_step];
    final slots = type == null ? const <_Slot>[] : _slots[type]!;

    final canNext = switch (_step) {
      _Step.name => _name.text.trim().isNotEmpty,
      // Never gray: pressed too early, it says what's missing.
      _Step.code || _Step.lectures || _Step.practices || _Step.labs => true,
      _Step.done => false,
    };
    final nextLabel = switch (_step) {
      _Step.code when _code.text.trim().isEmpty => l.skip,
      _Step.lectures ||
      _Step.practices when slots.every((s) => s.untouched) => l.skip,
      _Step.labs => l.addCourse,
      _ => l.next,
    };
    void next() => unawaited(_next());

    Widget heading(String title, [String? body]) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.headlineSmall),
        if (body != null) ...[
          const SizedBox(height: 8),
          Text(
            body,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );

    final content = switch (_step) {
      _Step.name => [
        heading(l.builderNameTitle),
        const SizedBox(height: 20),
        TextField(
          controller: _name,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: l.courseName,
            hintText: l.builderNameHint,
          ),
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) {
            if (canNext) next();
          },
        ),
      ],
      _Step.code => [
        heading(l.builderCodeTitle(_name.text.trim()), l.builderCodeBody),
        const SizedBox(height: 20),
        TextField(
          controller: _code,
          autofocus: true,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: l.courseCode),
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => next(),
        ),
      ],
      _Step.lectures || _Step.practices || _Step.labs => [
        heading(switch (_step) {
          _Step.lectures => l.builderLecturesTitle,
          _Step.practices => l.builderPracticesTitle,
          _ => l.builderLabsTitle,
        }, l.builderMeetingsBody),
        const SizedBox(height: 16),
        for (final slot in slots)
          _SlotCard(
            key: slot.card,
            slot: slot,
            days: _orderedDays(semester),
            onChanged: () => setState(() {}),
            onTime: (start) => _chooseTime(slot, start: start),
            onRemove: () => setState(() {
              slots.remove(slot);
              slot.room.dispose();
            }),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
            onPressed: () => setState(() => slots.add(_Slot())),
            icon: const Icon(LecIcons.add),
            label: Text(
              slots.isEmpty ? l.builderAddTime : l.builderAnotherTime,
            ),
          ),
        ),
        if (data != null) ...[
          const SizedBox(height: 24),
          Text(l.builderYourWeek, style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          _Week(
            data: data,
            current: _slots,
            name: _name.text.trim(),
            colorKey: _colorKey(data.courses),
          ),
        ],
      ],
      _Step.done => [
        heading(l.builderDoneTitle(_lastName), l.builderDoneBody),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            // Once the course is back from the database: the editor reads
            // it when it opens.
            onPressed: _lastId == null || data?.course(_lastId!) == null
                ? null
                : () => context.push('/course-editor?id=$_lastId'),
            icon: const Icon(LecIcons.edit),
            label: Text(l.builderEditDetails),
          ),
        ),
        if (data != null) ...[const SizedBox(height: 12), _Week(data: data)],
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _another,
          icon: const Icon(LecIcons.add),
          label: Text(l.builderAnother),
        ),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: _finish, child: Text(l.builderFinish)),
      ],
    };

    // Name, number and three kinds of meetings: five steps a course.
    const steps = 5;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.builderTitle),
          leading: IconButton(
            tooltip: l.close,
            icon: const Icon(LecIcons.close),
            onPressed: _close,
          ),
          bottom: _step == _Step.done
              ? null
              : PreferredSize(
                  preferredSize: const Size.fromHeight(4),
                  child: LinearProgressIndicator(
                    value: (_step.index + 1) / steps,
                  ),
                ),
        ),
        body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            // Not a lazy list: a card out of view can be scrolled to.
            child: SingleChildScrollView(
              key: ValueKey(_step),
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: content,
              ),
            ),
          ),
        ),
        bottomNavigationBar: _step == _Step.done
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l.builderStep(_added + 1, _step.index + 1, steps),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      if (_step != _Step.name)
                        TextButton(onPressed: _back, child: Text(l.back)),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: canNext ? next : null,
                        child: Text(nextLabel),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  /// The semester's shown days, in its week's order.
  static List<int> _orderedDays(SemesterInfo? semester) {
    final start = semester?.weekStart ?? DateTime.sunday;
    final shown = semester?.visibleDays ?? const {7, 1, 2, 3, 4};
    return [for (var i = 0; i < 7; i++) (start - 1 + i) % 7 + 1]
        .where(shown.contains)
        .toList();
  }
}

/// One time the course meets: days, hours, room.
class _SlotCard extends StatelessWidget {
  const _SlotCard({
    super.key,
    required this.slot,
    required this.days,
    required this.onChanged,
    required this.onTime,
    required this.onRemove,
  });

  final _Slot slot;
  final List<int> days;
  final VoidCallback onChanged;
  final void Function(bool start) onTime;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final fmt = Fmt.of(context);
    final theme = Theme.of(context);
    final badEnd =
        slot.start != null && slot.end != null && slot.end! <= slot.start!;
    Widget time(String label, int? value, bool start) => Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: () => onTime(start),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: const Icon(LecIcons.time),
            errorText: !start && badEnd
                ? l.endAfterStartError
                : value == null && slot.showMissing
                ? l.builderTimeMissing
                : null,
          ),
          child: Text(value == null ? l.timetableChoose : fmt.time(value)),
        ),
      ),
    );
    return Card.outlined(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: WeekdayRow(
                days: days,
                selected: slot.days,
                onToggle: (d, on) {
                  on ? slot.days.add(d) : slot.days.remove(d);
                  onChanged();
                },
              ),
            ),
            if (slot.showMissing && slot.days.isEmpty)
              Semantics(
                liveRegion: true,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 4, top: 6),
                  child: Text(
                    l.builderDaysMissing,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  time(l.startTime, slot.start, true),
                  const SizedBox(width: 12),
                  time(l.endTime, slot.end, false),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: TextField(
                controller: slot.room,
                onChanged: (_) => onChanged(),
                decoration: InputDecoration(
                  labelText: l.location,
                  prefixIcon: const Icon(LecIcons.location),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    dense: true,
                    title: Text(
                      l.everyOtherWeek,
                      style: theme.textTheme.bodyMedium,
                    ),
                    value: slot.everyOtherWeek,
                    onChanged: (on) {
                      slot.everyOtherWeek = on ?? false;
                      onChanged();
                    },
                  ),
                ),
                IconButton(
                  tooltip: l.remove,
                  icon: const Icon(LecIcons.delete),
                  onPressed: onRemove,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The semester's week: its courses so far, and the one being added.
class _Week extends StatelessWidget {
  const _Week({
    required this.data,
    this.current = const {},
    this.name = '',
    this.colorKey = 'ocean',
  });

  final SemesterData data;
  final Map<SessionType, List<_Slot>> current;
  final String name;
  final String colorKey;

  @override
  Widget build(BuildContext context) {
    final semester = data.semester;
    final courses = {for (final c in data.courses) c.id: c};
    final blocks = [
      for (final m in data.meetings)
        if (m.kind == MeetingKind.weekly &&
            m.weekday != null &&
            courses[m.courseId] != null)
          MiniWeekBlock(
            weekday: m.weekday!,
            startMin: m.startMin,
            endMin: m.endMin,
            colorKey: courses[m.courseId]!.colorKey,
            label: courses[m.courseId]!.shortName.isNotEmpty
                ? courses[m.courseId]!.shortName
                : courses[m.courseId]!.name,
            faint: m.type == SessionType.reception,
          ),
      for (final slot in current.values.expand((s) => s))
        if (slot.complete)
          for (final d in slot.days)
            MiniWeekBlock(
              weekday: d,
              startMin: slot.start!,
              endMin: slot.end!,
              colorKey: colorKey,
              label: name,
            ),
    ];
    return Card.outlined(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 12, 12),
        child: MiniWeek(
          days: _CourseBuilderPageState._orderedDays(semester),
          blocks: blocks,
        ),
      ),
    );
  }
}
