import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/backup/snapshot_service.dart';
import '../../core/backup/timetable_import.dart';
import '../../core/icons/lec_icons.dart';
import '../../domain/local_date.dart';
import '../../domain/schedule_types.dart';
import '../../l10n/gen/app_localizations.dart';
import '../onboarding/first_run.dart';
import '../session/session_actions.dart';
import 'holidays_sheet.dart';
import 'timetable_check.dart';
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

  /// Why the answer can't be read.
  FormatException? _error;
  bool _saving = false;

  /// A chatbot was opened from here: coming back goes on to its answer, once.
  bool _awaiting = false;
  late final _lifecycle = AppLifecycleListener(onResume: _back);

  /// Whether to add the usual Jewish and Israeli days off to a new semester:
  /// as in the semester form, until the user chooses.
  bool? _holidays;
  bool _inIsrael = false;

  /// Every field the check step has asked for, as (kind, course, meeting),
  /// and what the chatbot left out that's optional. Kept here, for the draft,
  /// so a field stays when the user goes Back and Next again.
  final _asked = <(TimetableGapKind, int?, int?)>{};
  List<int> _missingCodes = const [];
  List<(int, int)> _missingWeeks = const [];

  @override
  void initState() {
    super.initState();
    _lifecycle;
    deviceInIsrael().then((israel) {
      if (israel && mounted) setState(() => _inIsrael = true);
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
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

  /// The semester the courses go into, if not a new one.
  SemesterInfo? get _into => ref
      .read(semestersProvider)
      .value
      ?.firstWhereOrNull((s) => s.id == widget.semesterId);

  /// What the chatbot is told, in the app's language.
  String get _instructions => timetableInstructions(
    language: switch (Localizations.localeOf(context).languageCode) {
      'he' => 'Hebrew',
      _ => 'English',
    },
    semester: _into,
  );

  /// Back in LecCheck after opening a chatbot.
  void _back() {
    if (!_awaiting || !mounted) return;
    _awaiting = false;
    if (_step == _Step.chatbot) _go(_Step.answer);
  }

  void _read(String text) {
    setState(() {
      _draft = null;
      _landed = false;
      _error = null;
      _asked.clear();
      _missingCodes = const [];
      _missingWeeks = const [];
      if (text.trim().isEmpty) return;
      try {
        final draft = _draft = TimetableDraft.read(text);
        if (_into case final into?) draft.addTo(into);
        _missingCodes = draft.coursesWithoutCode.toList();
        _missingWeeks = draft.meetingsWithoutFirstWeek.toList();
      } on FormatException catch (e) {
        _error = e;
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

  /// Copies [text] for the chat, and says so.
  Future<void> _copy(String text, String copied) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: text));
    messenger.showSnackBar(SnackBar(content: Text(copied)));
  }

  Future<void> _copyInstructions() =>
      _copy(_instructions, AppLocalizations.of(context).timetableWizCopied);

  /// Copies the instructions, then opens the chatbot to paste them in.
  Future<void> _openChatbot(String url) async {
    await _copyInstructions();
    if (!mounted) return;
    _awaiting = true;
    await openUrl(url, context: context);
  }

  /// Copies what to tell the chatbot about an answer that can't be read.
  Future<void> _copyFix(FormatException error) {
    final l = AppLocalizations.of(context);
    return _copy(
      error is NoFileInReply
          ? l.timetableAskFile
          : l.timetableFixMessage(error.message),
      l.timetableFixCopied,
    );
  }

  Future<void> _download() async {
    await FilePicker.saveFile(
      fileName: 'leccheck-timetable-prompt.md',
      bytes: utf8.encode(_instructions),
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
        _error = const FormatException("The file isn't text.");
      });
      return;
    }
    if (mounted) _answer(text);
  }

  Future<void> _add(ParsedTimetable timetable) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final holidays = timetable.base == null && _addHolidays
        ? presetHolidays(
            ref.read(sharedPrefsProvider),
            timetable.semester.start,
            timetable.semester.end,
            l,
          )
        : const <LocalDate, String>{};
    setState(() => _saving = true);
    try {
      await ref.read(snapshotServiceProvider).take(SnapshotReason.beforeImport);
      await timetable.save(ref.read(repositoryProvider), holidays: holidays);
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

  bool get _addHolidays =>
      _holidays ??
      (_inIsrael || Localizations.localeOf(context).languageCode == 'he');

  @override
  Widget build(BuildContext context) {
    // Keeps the semesters loaded: [_into] only reads them.
    ref.watch(semestersProvider);
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final draft = _draft;
    final error = _error;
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
              onPressed: _copyInstructions,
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
                errorText: switch (error) {
                  null => null,
                  PastedInstructions() => l.timetablePastedInstructions,
                  NoFileInReply() => l.timetableNoFile,
                  _ => l.timetableUnreadable,
                },
                errorMaxLines: 6,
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
        if (error != null && error is! PastedInstructions)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: FilledButton.tonalIcon(
                onPressed: () => _copyFix(error),
                icon: const Icon(LecIcons.copy),
                label: Text(l.timetableFix),
              ),
            ),
          ),
      ],
      _Step.check => [
        heading(l.timetableWizCheckTitle, l.timetableWizCheckBody),
        if (draft != null) ...[
          const SizedBox(height: 20),
          Card.outlined(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 12, 12),
              child: DraftWeek(draft: draft, land: !_landed),
            ),
          ),
          const SizedBox(height: 16),
          TimetableCheck(
            key: ObjectKey(draft),
            draft: draft,
            asked: _asked,
            missingCodes: _missingCodes,
            missingWeeks: _missingWeeks,
            holidays: _addHolidays,
            onHolidays: (on) => setState(() => _holidays = on),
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
