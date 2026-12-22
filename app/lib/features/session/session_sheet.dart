import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/last_undo.dart';
import '../../app/adaptive.dart';
import '../../app/format.dart';
import '../../app/labels.dart';
import '../../app/providers.dart';
import '../../app/recordings_controller.dart';
import '../../app/shortcuts.dart';
import '../../app/theme/colors.dart';
import '../../app/widgets/common.dart';
import '../../core/icons/lec_icons.dart';
import '../../core/recordings/panopto_connection.dart';
import '../../domain/local_date.dart';
import '../../domain/occurrence.dart';
import '../../domain/schedule_types.dart';
import '../../l10n/gen/app_localizations.dart';
import 'panopto_find.dart';
import 'session_actions.dart';
import 'status_buttons.dart';

/// Opens session details: a draggable bottom sheet on phones, a dialog on
/// wider windows and on desktop. [inWeek]: opened from Week, so there's no
/// Show in Week.
Future<void> showSessionSheet(
  BuildContext context,
  String sessionId, {
  bool inWeek = false,
}) {
  if (AppIdiom.isDesktop || WindowSize.of(context) != WindowSize.compact) {
    return showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 760),
          child: SessionSheet(sessionId: sessionId, inWeek: inWeek),
        ),
      ),
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (context, controller) => SessionSheet(
        sessionId: sessionId,
        scrollController: controller,
        inWeek: inWeek,
      ),
    ),
  );
}

class SessionSheet extends ConsumerStatefulWidget {
  const SessionSheet({
    super.key,
    required this.sessionId,
    this.scrollController,
    this.onClose,
    this.inWeek = false,
  });

  final String sessionId;
  final ScrollController? scrollController;

  /// Shown in Week (a sheet opened there, or its side panel): no Show in
  /// Week.
  final bool inWeek;

  /// Closes the details (e.g. after removing the session). Defaults to
  /// popping the sheet or dialog; the week side panel deselects instead.
  final VoidCallback? onClose;

  @override
  ConsumerState<SessionSheet> createState() => _SessionSheetState();
}

class _SessionSheetState extends ConsumerState<SessionSheet> {
  final _subject = TextEditingController();
  final _notes = TextEditingController();
  final _recording = TextEditingController();

  /// What the last Find in Panopto said.
  String? _findNote;
  final _subjectFocus = FocusNode();
  final _notesFocus = FocusNode();
  final _recordingFocus = FocusNode();
  Timer? _subjectTimer;
  Timer? _notesTimer;
  Timer? _recordingTimer;
  Occurrence? _last;

  /// The saved recording link is open for editing.
  bool _editingRecording = false;

  /// The session had a link when the field got focus: [found] says whether
  /// Panopto had found it. Leaving the field empty then asks what Panopto
  /// may do (Panopto recordings).
  ({bool found})? _linkBeforeEditing;

  /// Captured up front: pending edits are flushed in dispose(), where `ref`
  /// may no longer be used.
  late final _repo = ref.read(repositoryProvider);

  @override
  void initState() {
    super.initState();
    _repo; // initialize while ref is valid
    _recordingFocus.addListener(_onRecordingFocus);
  }

  /// Leaving the field saves what's there and shows it as a link.
  void _onRecordingFocus() {
    final session = _last;
    if (_recordingFocus.hasFocus) {
      final had = session?.recordingUrl?.trim().isNotEmpty ?? false;
      _linkBeforeEditing = had ? (found: session!.recordingAuto) : null;
      return;
    }
    Future<void>? saving;
    if (_recordingTimer?.isActive ?? false) {
      _recordingTimer!.cancel();
      if (session != null) {
        saving = _repo.setRecordingUrl(session, _recording.text);
      }
    }
    final before = _linkBeforeEditing;
    _linkBeforeEditing = null;
    if (!mounted) return;
    setState(() => _editingRecording = false);
    if (session != null && before != null && _recording.text.trim().isEmpty) {
      _askAfterRemoving(session, found: before.found, saving: saving);
    }
  }

  /// Panopto recordings: a link was removed. A link the user had pasted may
  /// be filled from Panopto; one Panopto found may have been removed by
  /// mistake. Either way the removal is saved first (`''`), and only a
  /// "yes" here opens the session to found links again.
  Future<void> _askAfterRemoving(
    Occurrence session, {
    required bool found,
    Future<void>? saving,
  }) async {
    final panopto = ref.read(panoptoProvider);
    final inUse =
        found ||
        panopto.status != PanoptoStatus.off ||
        (ref.read(foundRecordingCountProvider).value ?? 0) > 0;
    if (!inUse) return;
    final l = AppLocalizations.of(context);
    final allow = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(found ? l.panoptoAskFoundTitle : l.panoptoAskFindTitle),
        content: Text(found ? l.panoptoAskFoundBody : l.panoptoAskFindBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(found ? l.panoptoRemoveIt : l.panoptoLeaveEmpty),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(found ? l.panoptoPutBack : l.panoptoFindIt),
          ),
        ],
      ),
    );
    if (allow != true) return;
    await saving;
    await _repo.allowFoundRecording(session);
    if (found) return;
    if (panopto.status == PanoptoStatus.connected) {
      unawaited(
        ref.read(panoptoProvider.notifier).lookNow(courseId: session.courseId),
      );
    } else if (panopto.status != PanoptoStatus.elsewhere && mounted) {
      // Set up on another device, that one's looks fill it in. Otherwise
      // nothing will: say why.
      await explainPanoptoUnavailable(context, ref);
    }
  }

  @override
  void dispose() {
    _flush();
    _subject.dispose();
    _notes.dispose();
    _recording.dispose();
    _subjectFocus.dispose();
    _notesFocus.dispose();
    _recordingFocus.dispose();
    super.dispose();
  }

  void _flush() {
    final session = _last;
    if (session == null) return;
    if (_subjectTimer?.isActive ?? false) {
      _subjectTimer!.cancel();
      _repo.setSessionSubject(session, _subject.text);
    }
    if (_notesTimer?.isActive ?? false) {
      _notesTimer!.cancel();
      _repo.setSessionNotes(session, _notes.text);
    }
    if (_recordingTimer?.isActive ?? false) {
      _recordingTimer!.cancel();
      _repo.setRecordingUrl(session, _recording.text);
    }
  }

  /// Keeps the text fields in sync with the database without clobbering what
  /// the user is typing.
  void _syncControllers(Occurrence session) {
    if (!_subjectFocus.hasFocus && _subject.text != session.subject) {
      _subject.text = session.subject;
    }
    if (!_notesFocus.hasFocus && _notes.text != session.notes) {
      _notes.text = session.notes;
    }
    final url = session.recordingUrl ?? '';
    if (!_recordingFocus.hasFocus && _recording.text != url) {
      _recording.text = url;
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider(widget.sessionId));
    if (session == null) return const SizedBox.shrink();
    _last = session;
    // Kept up to date for the question after removing a link.
    ref.watch(foundRecordingCountProvider);
    _syncControllers(session);

    final l = AppLocalizations.of(context);
    final fmt = Fmt.of(context);
    final theme = Theme.of(context);
    final course = ref.watch(courseProvider(session.courseId));
    final meeting = ref.watch(meetingProvider(session.meetingId));
    final numbers = ref.watch(
      userPrefsProvider.select((p) => p.value?.meetingNumbers ?? true),
    );
    final tone = CourseColors.of(context).tone(course?.colorKey ?? 'ocean');
    final repo = ref.read(repositoryProvider);
    final today = ref.watch(todayProvider);
    final holiday = session.canceledByNoClassDay
        ? ref.watch(noClassLabelProvider(session.date))
        : null;

    // Find in Panopto: in every build that can use Panopto. Where this
    // device can't look yet, it says why and what to do.
    final panopto = ref.watch(panoptoProvider);
    final canUsePanopto =
        panopto.status == PanoptoStatus.connected ||
        ref.watch(panoptoRedirectProvider) != null;
    final findButton = canUsePanopto
        ? IconButton(
            key: const ValueKey('find-in-panopto'),
            tooltip: l.panoptoFindHere,
            onPressed: panopto.busy
                ? null
                : () async {
                    if (panopto.status != PanoptoStatus.connected) {
                      await explainPanoptoUnavailable(context, ref);
                      return;
                    }
                    setState(() => _findNote = null);
                    final note = await findInPanopto(context, ref, session);
                    if (mounted) setState(() => _findNote = note);
                  },
            icon: panopto.busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(LecIcons.search),
          )
        : null;

    final links = <NamedLink>[
      if (course != null && course.website.isNotEmpty)
        NamedLink(title: l.courseWebsite, url: course.website),
      ...?course?.links,
      ...?meeting?.links,
    ].where((link) => link.url.isNotEmpty).toList();

    // Tapping the current status takes it away.
    Future<void> setStatus(AttendanceStatus status) async {
      final next = status == session.explicitStatus ? null : status;
      if (!await confirmEarlyAttended(context, ref, session, next)) return;
      await repo.setStatus(session, next);
    }

    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: tone.container,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(session.type.icon, color: tone.onContainer),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(course?.name ?? '', style: theme.textTheme.titleLarge),
                  Text(
                    sessionTitle(session, l, numbers: numbers),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _InfoRow(
          icon: LecIcons.date,
          text:
              '${fmt.relativeDay(session.date, today, l)} · ${fmt.timeRange(session.startMin, session.endMin)}',
          trailing: widget.inWeek
              ? null
              : TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () {
                    final show = showInWeek(ref, session);
                    (widget.onClose ?? () => Navigator.pop(context))();
                    show();
                  },
                  icon: const Icon(LecIcons.week, size: 18),
                  label: Text(l.showInWeek),
                ),
        ),
        if (session.location.isNotEmpty)
          _InfoRow(icon: LecIcons.location, text: session.location),
        if (course != null && course.lecturer.isNotEmpty)
          _InfoRow(icon: LecIcons.lecturer, text: course.lecturer),
        if (session.isMoved)
          _InfoRow(
            icon: LecIcons.moved,
            text: l.movedLabel,
            color: theme.colorScheme.tertiary,
          ),
        if (session.canceledByNoClassDay)
          _InfoRow(
            icon: LecIcons.holiday,
            text: holiday == null || holiday.isEmpty
                ? l.canceledByHolidayHint
                : l.canceledForHoliday(holiday),
            color: theme.colorScheme.tertiary,
          ),
      ],
    );

    // Keys 1–6 mark the session (while not typing in the notes).
    return CallbackShortcuts(
      bindings: {
        for (final (i, status) in markableStatuses.indexed)
          UnlessTyping(SingleActivator(_digitKeys[i])): () => setStatus(status),
      },
      child: Focus(
        autofocus: true,
        child: ListView(
          controller: widget.scrollController,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            // Desktop: details can be selected and copied with the mouse.
            if (AppIdiom.isDesktop) SelectionArea(child: info) else info,
            const SizedBox(height: 20),
            Text(l.status, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            StatusButtonGroup(
              selected: session.explicitStatus,
              onSelected: setStatus,
            ),
            // Canceled sessions never count, so there's nothing to switch.
            if (!session.isCanceled) ...[
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(LecIcons.target),
                title: Text(l.countsTowardAttendance),
                subtitle: session.excluded
                    ? Text(l.countsTowardAttendanceOff)
                    : null,
                value: !session.excluded,
                onChanged: (counts) =>
                    repo.setExcluded(session, excluded: !counts),
              ),
            ],
            const SizedBox(height: 20),
            TextField(
              controller: _subject,
              focusNode: _subjectFocus,
              maxLength: subjectMaxLength,
              buildCounter: notesCounter,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: l.sessionSubject,
                hintText: l.sessionSubjectHint,
                prefixIcon: const Icon(LecIcons.subject),
              ),
              onChanged: (text) {
                _subjectTimer?.cancel();
                _subjectTimer = Timer(
                  const Duration(milliseconds: 600),
                  () => repo.setSessionSubject(session, text),
                );
              },
              onSubmitted: (_) => _flush(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notes,
              focusNode: _notesFocus,
              minLines: 2,
              maxLines: 6,
              maxLength: notesMaxLength,
              buildCounter: notesCounter,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l.sessionNotes,
                hintText: l.sessionNotesHint,
                prefixIcon: const Icon(LecIcons.notes),
              ),
              onChanged: (text) {
                _notesTimer?.cancel();
                _notesTimer = Timer(
                  const Duration(milliseconds: 600),
                  () => repo.setSessionNotes(session, text),
                );
              },
            ),
            const SizedBox(height: 12),
            if (_recording.text.trim().isNotEmpty &&
                !_editingRecording &&
                !_recordingFocus.hasFocus)
              Row(
                children: [
                  Expanded(
                    child: ListTile(
                      contentPadding: const EdgeInsetsDirectional.only(
                        start: 12,
                        end: 8,
                      ),
                      leading: const Icon(LecIcons.recording),
                      title: Text(
                        l.recordingLink,
                        style: TextStyle(color: theme.colorScheme.primary),
                      ),
                      subtitle: session.recordingAuto
                          ? Text(l.panoptoFoundMark)
                          : null,
                      trailing: Icon(
                        LecIcons.openLink,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                      onTap: () =>
                          openUrl(_recording.text.trim(), context: context),
                    ),
                  ),
                  IconButton(
                    tooltip: l.edit,
                    icon: const Icon(LecIcons.edit),
                    onPressed: () => setState(() => _editingRecording = true),
                  ),
                  ?findButton,
                ],
              )
            else
              TextField(
                controller: _recording,
                focusNode: _recordingFocus,
                autofocus: _editingRecording,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: l.recordingLink,
                  hintText: 'https://',
                  prefixIcon: const Icon(LecIcons.recording),
                  suffixIcon: findButton,
                ),
                onTapOutside: (_) => _recordingFocus.unfocus(),
                onChanged: (text) {
                  if (_findNote != null) setState(() => _findNote = null);
                  _recordingTimer?.cancel();
                  _recordingTimer = Timer(
                    const Duration(milliseconds: 600),
                    () => repo.setRecordingUrl(session, text),
                  );
                },
              ),
            // What Find in Panopto found, in the sheet itself.
            if (_findNote case final note?)
              Padding(
                key: const ValueKey('find-note'),
                padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      LecIcons.info,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        note,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (links.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(l.courseLinks, style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final link in links)
                    ActionChip(
                      avatar: const Icon(LecIcons.link, size: 18),
                      label: Text(link.title.isEmpty ? link.url : link.title),
                      onPressed: () => openUrl(link.url, context: context),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            Text(l.thisWeekOnly, style: theme.textTheme.titleSmall),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(LecIcons.moved),
              title: Text(l.moveSession),
              onTap: () => showMoveSessionDialog(context, ref, session),
            ),
            if (session.isMoved)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(LecIcons.undo),
                title: Text(l.resetChanges),
                onTap: () => repo.resetSessionMove(session),
              ),
            if (session.isOneOff)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(LecIcons.delete, color: theme.colorScheme.error),
                title: Text(
                  l.removeOneTime,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
                onTap: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final close = widget.onClose ?? () => Navigator.pop(context);
                  close();
                  final receipt = await repo.deleteMeeting(session.meetingId);
                  final undo = ref
                      .read(lastUndoProvider)
                      .remember(() => repo.undoDeletion(receipt));
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(l.removeOneTime),
                      action: SnackBarAction(label: l.undo, onPressed: undo),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

const _digitKeys = [
  LogicalKeyboardKey.digit1,
  LogicalKeyboardKey.digit2,
  LogicalKeyboardKey.digit3,
  LogicalKeyboardKey.digit4,
  LogicalKeyboardKey.digit5,
  LogicalKeyboardKey.digit6,
];

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.text,
    this.color,
    this.trailing,
  });

  final IconData icon;
  final String text;
  final Color? color;

  /// At the row's end (the date row's Show in Week).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = color ?? theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(icon, size: 18, color: c),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(color: c),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Lets the user change date, time or room of one session.
Future<void> showMoveSessionDialog(
  BuildContext context,
  WidgetRef ref,
  Occurrence session,
) => showDialog<void>(
  context: context,
  builder: (_) => _MoveSessionDialog(session: session),
);

class _MoveSessionDialog extends ConsumerStatefulWidget {
  const _MoveSessionDialog({required this.session});
  final Occurrence session;

  @override
  ConsumerState<_MoveSessionDialog> createState() => _MoveSessionDialogState();
}

class _MoveSessionDialogState extends ConsumerState<_MoveSessionDialog> {
  late LocalDate _date = widget.session.date;
  late int _start = widget.session.startMin;
  late int _end = widget.session.endMin;
  late final _location = TextEditingController(text: widget.session.location);

  @override
  void dispose() {
    _location.dispose();
    super.dispose();
  }

  Future<void> _pickTime(bool start) async {
    final minutes = await pickTime(context, start ? _start : _end);
    if (minutes == null) return;
    setState(() {
      if (start) {
        final length = _end - _start;
        _start = minutes;
        _end = (minutes + length).clamp(minutes + 5, 24 * 60 - 1);
      } else {
        _end = minutes;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final fmt = Fmt.of(context);
    final valid = _end > _start;
    return AlertDialog(
      title: Text(l.moveSession),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LecIcons.date),
            title: Text(fmt.longDate(_date)),
            onTap: () async {
              final picked = await pickDate(context, _date);
              if (picked != null) setState(() => _date = picked);
            },
          ),
          Row(
            children: [
              Expanded(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(LecIcons.time),
                  title: Text(fmt.time(_start)),
                  subtitle: Text(l.startTime),
                  onTap: () => _pickTime(true),
                ),
              ),
              Expanded(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(fmt.time(_end)),
                  subtitle: Text(l.endTime),
                  onTap: () => _pickTime(false),
                ),
              ),
            ],
          ),
          if (!valid)
            Text(
              l.endAfterStartError,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          const SizedBox(height: 8),
          TextField(
            controller: _location,
            decoration: InputDecoration(
              labelText: l.location,
              prefixIcon: const Icon(LecIcons.location),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: valid
              ? () {
                  ref
                      .read(repositoryProvider)
                      .moveSession(
                        widget.session,
                        date: _date,
                        startMin: _start,
                        endMin: _end,
                        location: _location.text.trim(),
                      );
                  Navigator.pop(context);
                }
              : null,
          child: Text(l.save),
        ),
      ],
    );
  }
}
