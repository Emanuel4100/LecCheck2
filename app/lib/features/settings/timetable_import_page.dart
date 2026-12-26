import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/adaptive.dart';
import '../../app/format.dart';
import '../../app/labels.dart';
import '../../app/providers.dart';
import '../../app/theme/colors.dart';
import '../../app/theme/motion.dart';
import '../../app/widgets/mini_week.dart';
import '../../core/backup/snapshot_service.dart';
import '../../core/backup/timetable_import.dart';
import '../../core/icons/lec_icons.dart';
import '../../domain/local_date.dart';
import '../../domain/schedule_types.dart';
import '../../l10n/gen/app_localizations.dart';
import '../onboarding/first_run.dart';
import '../session/session_actions.dart';
import 'timetable_sketches.dart';

/// Import a timetable through the user's own chatbot, as a wizard: a
/// picture of the timetable, our instructions to the chatbot, its answer
/// pasted back, then checked here. It only ever adds: a new semester, or the
/// courses to [semesterId] when that has none.
class TimetableImportPage extends ConsumerStatefulWidget {
  const TimetableImportPage({super.key, this.semesterId});

  /// A semester without courses to fill (Today's "No courses yet").
  final String? semesterId;

  @override
  ConsumerState<TimetableImportPage> createState() =>
      _TimetableImportPageState();
}

/// The chatbots offered by name, with the page that starts a chat.
const _chatbots = [
  ('ChatGPT', 'https://chatgpt.com/'),
  ('Gemini', 'https://gemini.google.com/app'),
  ('Claude', 'https://claude.ai/new'),
];

enum _Step { picture, chatbot, answer, check }

class _TimetableImportPageState extends ConsumerState<TimetableImportPage> {
  final _text = TextEditingController();
  var _step = _Step.picture;
  TimetableDraft? _draft;
  String? _error;

  /// What was pasted is LecCheck's instructions, not the chatbot's answer.
  bool _pastedInstructions = false;
  bool _saving = false;

  /// Every field the check step has asked for, as (kind, course, meeting),
  /// and the courses the chatbot wrote without a number. Kept here, for the
  /// draft, so a field stays when the user goes Back and Next again.
  final _asked = <(TimetableGapKind, int?, int?)>{};
  List<int> _missingCodes = const [];

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// The answer's classes have dropped into the week: once for each answer,
  /// not again after Back and Next.
  bool _landed = false;

  void _go(_Step step) => setState(() {
    if (_step == _Step.check) _landed = true;
    _step = step;
  });

  void _read(String text) {
    setState(() {
      _draft = null;
      _landed = false;
      _error = null;
      _pastedInstructions = false;
      _asked.clear();
      _missingCodes = const [];
      if (text.trim().isEmpty) return;
      try {
        final draft = _draft = TimetableDraft.read(text);
        final into = ref
            .read(semestersProvider)
            .value
            ?.firstWhereOrNull((s) => s.id == widget.semesterId);
        if (into != null) draft.addTo(into);
        _missingCodes = draft.coursesWithoutCode.toList();
      } on PastedInstructions catch (e) {
        _error = e.message;
        _pastedInstructions = true;
      } on FormatException catch (e) {
        _error = e.message;
      }
    });
  }

  /// ✕ in the answer's field: a wrong paste or a slip, gone in one tap.
  void _clear() {
    _text.clear();
    _read('');
  }

  /// The answer, from wherever it came: on to checking it if it reads.
  void _answer(String text) {
    _text.text = text;
    _read(text);
    if (_draft != null) _go(_Step.check);
  }

  Future<void> _copy() async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(const ClipboardData(text: timetablePrompt));
    messenger.showSnackBar(SnackBar(content: Text(l.timetableWizCopied)));
  }

  /// Copies the instructions, then opens the chatbot to paste them in.
  Future<void> _openChatbot(String url) async {
    await _copy();
    if (mounted) await openUrl(url, context: context);
  }

  Future<void> _download() async {
    await FilePicker.saveFile(
      fileName: 'leccheck-timetable-prompt.md',
      bytes: utf8.encode(timetablePrompt),
      allowedExtensions: const ['md'],
    );
  }

  Future<void> _paste() async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '';
    if (!mounted) return;
    if (text.trim().isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(l.timetableWizNothing)));
      return;
    }
    _answer(text);
  }

  Future<void> _pick() async {
    final file = await FilePicker.pickFile();
    if (file == null) return;
    final String text;
    try {
      text = utf8.decode(await file.readAsBytes());
    } on FormatException {
      if (!mounted) return;
      setState(() {
        _draft = null;
        _error = "The file isn't text.";
      });
      return;
    }
    if (mounted) _answer(text);
  }

  Future<void> _add(ParsedTimetable timetable) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    setState(() => _saving = true);
    try {
      await ref.read(snapshotServiceProvider).take(SnapshotReason.beforeImport);
      await timetable.save(ref.read(repositoryProvider));
    } on Object catch (e) {
      debugPrint('Timetable import failed: $e');
      messenger.showSnackBar(SnackBar(content: Text(l.timetableSaveFailed)));
      if (mounted) setState(() => _saving = false);
      return;
    }
    ref
        .read(activeSemesterChoiceProvider.notifier)
        .select(timetable.semester.id);
    ref.read(pastClassesProvider.notifier).ask(timetable.semester.id, [
      for (final c in timetable.courses) c.course.id,
    ]);
    messenger.showSnackBar(
      SnackBar(content: Text(l.timetableAdded(timetable.semester.name))),
    );
    router.go('/today');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final draft = _draft;
    final steps = _Step.values.length;

    Widget heading(String title, String body) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
          body,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
    Widget tip(String text) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LecIcons.info, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );

    final content = switch (_step) {
      _Step.picture => [
        const TimetableSketch(),
        const SizedBox(height: 28),
        heading(l.timetableWizPictureTitle, l.timetableWizPictureBody),
        tip(l.timetableWizPictureWeek),
        tip(l.timetableWizPictureCodes),
      ],
      _Step.chatbot => [
        const ChatSketch(),
        const SizedBox(height: 28),
        heading(l.timetableWizChatTitle, l.timetableWizChatBody),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (name, url) in _chatbots)
              FilledButton.tonalIcon(
                onPressed: () => _openChatbot(url),
                icon: const Icon(LecIcons.openLink),
                label: Text(name),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(l.timetableWizChatOther, style: theme.textTheme.bodyMedium),
        Wrap(
          spacing: 8,
          children: [
            TextButton.icon(
              onPressed: _copy,
              icon: const Icon(LecIcons.copy),
              label: Text(l.timetableWizCopy),
            ),
            TextButton.icon(
              onPressed: _download,
              icon: const Icon(LecIcons.exportData),
              label: Text(l.timetableSavePrompt),
            ),
          ],
        ),
        tip(l.timetableWizChatQuestions),
      ],
      _Step.answer => [
        AnswerGuide(
          text: heading(l.timetableWizAnswerTitle, l.timetableWizAnswerBody),
          label: l.timetableWizPaste,
          onPaste: _paste,
          playing: _text.text.isEmpty,
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _pick,
          icon: const Icon(LecIcons.importData),
          label: Text(l.timetableChooseFile),
        ),
        const SizedBox(height: 20),
        // ✕ in the top corner (a field's own icons sit halfway down its
        // lines): a wrong paste or a slip, gone in one tap.
        Stack(
          children: [
            TextField(
              controller: _text,
              minLines: 3,
              maxLines: 6,
              keyboardType: TextInputType.multiline,
              decoration: InputDecoration(
                labelText: l.timetablePaste,
                // Room for the ✕, so the text never runs under it.
                contentPadding: const EdgeInsetsDirectional.fromSTEB(
                  16,
                  16,
                  48,
                  16,
                ),
                errorText: _error == null
                    ? null
                    : _pastedInstructions
                    ? l.timetablePastedInstructions
                    : l.timetableInvalid(_error!),
                errorMaxLines: 4,
              ),
              onChanged: _read,
            ),
            if (_text.text.isNotEmpty)
              PositionedDirectional(
                top: 4,
                end: 4,
                child: IconButton(
                  tooltip: l.clearText,
                  icon: const Icon(LecIcons.close),
                  onPressed: _clear,
                ),
              ),
          ],
        ),
        if (_error != null && !_pastedInstructions) tip(l.timetableWizAgain),
      ],
      _Step.check => [
        heading(l.timetableWizCheckTitle, l.timetableWizCheckBody),
        if (draft != null) ...[
          const SizedBox(height: 20),
          Card.outlined(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 12, 12),
              child: _DraftWeek(draft: draft, land: !_landed),
            ),
          ),
          const SizedBox(height: 16),
          _Preview(
            key: ObjectKey(draft),
            draft: draft,
            asked: _asked,
            missingCodes: _missingCodes,
            saving: _saving,
            onChanged: () => setState(() {}),
            onAdd: () => _add(draft.build()),
          ),
        ],
      ],
    };

    final at = _step.index;
    final canNext = switch (_step) {
      _Step.picture || _Step.chatbot => true,
      _Step.answer => draft != null,
      _Step.check => false,
    };
    return PopScope(
      // Back goes to the step before.
      canPop: at == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(_Step.values[at - 1]);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.timetableImport),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(4),
            child: LinearProgressIndicator(value: (at + 1) / steps),
          ),
        ),
        body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              key: ValueKey(_step),
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
              children: content,
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l.stepOf(at + 1, steps),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                if (at > 0)
                  TextButton(
                    onPressed: () => _go(_Step.values[at - 1]),
                    child: Text(l.back),
                  ),
                if (_step != _Step.check) ...[
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: canNext ? () => _go(_Step.values[at + 1]) : null,
                    child: Text(l.next),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The chatbot's weekly meetings as a week, beside the user's own timetable.
/// Its classes drop in when it's first shown ([land]).
class _DraftWeek extends StatefulWidget {
  const _DraftWeek({required this.draft, required this.land});

  final TimetableDraft draft;
  final bool land;

  @override
  State<_DraftWeek> createState() => _DraftWeekState();
}

class _DraftWeekState extends State<_DraftWeek>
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
class _Preview extends StatefulWidget {
  const _Preview({
    super.key,
    required this.draft,
    required this.asked,
    required this.missingCodes,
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
  final bool saving;
  final VoidCallback onChanged;
  final VoidCallback onAdd;

  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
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
        if (a.$2 != null) (a.$2!, a.$3!),
    }.toList()..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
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
              Text('${fmt.dayMonth(start)} – ${fmt.dayMonth(end)}'),
            const SizedBox(height: 8),
            for (final c in draft.courses)
              Text(
                '${isolated(c.name)}: '
                '${l.timetableMeetings(c.meetings.length)}',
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
                        Text(
                          '${meeting.course} · ${meeting.type.label(l)}',
                          style: theme.textTheme.labelLarge,
                        ),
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
                      ],
                    );
                  },
                ),
              ],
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

/// A known Sunday, to name weekdays.
final _aWeek = LocalDate(2026, 11, 15);
