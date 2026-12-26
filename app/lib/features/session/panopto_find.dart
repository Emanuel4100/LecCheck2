import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/adaptive.dart';
import '../../app/format.dart';
import '../../app/providers.dart';
import '../../app/recordings_controller.dart';
import '../../core/icons/lec_icons.dart';
import '../../core/recordings/panopto_api.dart';
import '../../core/recordings/panopto_connection.dart';
import '../../core/recordings/recording_linker.dart';
import '../../domain/occurrence.dart';
import '../../domain/recording_match.dart';
import '../../l10n/gen/app_localizations.dart';
import '../courses/panopto_group_choice.dart';
import '../settings/panopto_pairing.dart';
import '../settings/panopto_section.dart';

/// Find in Panopto where this device can't look: says why, and offers what
/// fixes it (set it up, use the account's setup here, or connect again).
Future<void> explainPanoptoUnavailable(
  BuildContext context,
  WidgetRef ref,
) async {
  final l = AppLocalizations.of(context);
  final view = ref.read(panoptoProvider);
  final device = view.device ?? '';
  final (title, body, action) = switch (view.status) {
    PanoptoStatus.elsewhere => (
      l.panoptoNotHereTitle(device),
      l.panoptoUseHereSubtitle(device),
      l.panoptoUseHere,
    ),
    PanoptoStatus.reconnect => (
      l.panoptoExpiredTitle,
      l.panoptoErrorReconnect,
      l.panoptoReconnect,
    ),
    _ => (l.panoptoNotSetUpTitle, l.panoptoNotSetUpBody, l.panoptoSetUp),
  };
  final go = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(LecIcons.recording),
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.notNow),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  if (go != true || !context.mounted) return;
  switch (view.status) {
    case PanoptoStatus.elsewhere:
      await usePanoptoHere(context, ref);
    case PanoptoStatus.reconnect:
      await reconnectPanopto(context, ref);
    case PanoptoStatus.off || PanoptoStatus.connected:
      await context.push('/panopto-setup');
  }
}

/// "Find in Panopto" in a session's sheet: finds this session's recording
/// now and fills its link. Several groups at its time: asks which one is
/// the user's and saves it for the meeting. A link the user pasted is only
/// replaced when they say so. Nothing fits: says why, and offers the day's
/// recordings to pick from.
///
/// Returns what to tell the user in the sheet (null: nothing). Not a
/// snack bar: that would show behind the sheet or dialog.
Future<String?> findInPanopto(
  BuildContext context,
  WidgetRef ref,
  Occurrence session,
) => _find(context, ref, session, asked: false);

Future<String?> _find(
  BuildContext context,
  WidgetRef ref,
  Occurrence session, {
  required bool asked,
}) async {
  final l = AppLocalizations.of(context);
  final controller = ref.read(panoptoProvider.notifier);
  final repo = ref.read(repositoryProvider);

  final SessionCheck check;
  try {
    check = await controller.checkSession(session);
  } on PanoptoException catch (e) {
    return panoptoErrorText(e.code, l);
  }
  if (!context.mounted) return null;

  final own = session.recordingUrl?.trim() ?? '';
  final pasted = own.isNotEmpty && !session.recordingAuto;
  if (check.found case final found?) {
    if (pasted) {
      // recordingIdOf gives the id in lower case.
      if (RecordingMatcher.recordingIdOf(own) == found.id.toLowerCase()) {
        return l.panoptoLinkMatches;
      }
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l.panoptoReplaceTitle),
          content: Text(l.panoptoReplaceBody(found.name)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l.panoptoKeepMine),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l.panoptoReplace),
            ),
          ],
        ),
      );
      if (replace != true) return null;
    }
    await repo.useFoundRecording(session, found.viewerUrl);
    return l.panoptoFoundHere;
  }

  if (check.question case final question? when !asked) {
    final group = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.panoptoWhichGroupTitle),
        content: SizedBox(
          width: 360,
          child: GroupChoice(
            options: question.options,
            selected: question.suggested,
            hint: question.hint,
            onSave: (group) => Navigator.pop(context, group),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.cancel),
          ),
        ],
      ),
    );
    if (group == null || !context.mounted) return null;
    // Saved for the meeting; its other sessions are found again too.
    await controller.answer(
      courseId: session.courseId,
      meetingId: session.meetingId,
      group: group,
    );
    if (!context.mounted) return null;
    final fresh = ref.read(sessionProvider(session.id)) ?? session;
    return _find(context, ref, fresh, asked: true);
  }

  final why = check.noFolder
      ? l.panoptoWhyNoFolder
      : switch (check.outcome) {
          SessionOutcome.notOver => l.panoptoWhyNotOver,
          SessionOutcome.processing => l.panoptoWhyProcessing,
          SessionOutcome.otherGroup => l.panoptoWhyOtherGroup,
          SessionOutcome.otherType => l.panoptoWhyOtherType,
          SessionOutcome.usedElsewhere => l.panoptoWhyUsedElsewhere,
          SessionOutcome.canceled => l.panoptoWhyCanceled,
          SessionOutcome.notRecorded => l.panoptoWhyNotRecorded,
          _ => l.panoptoWhyNoRecording,
        };
  final pick = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l.panoptoNothingTitle),
      content: Text(why),
      actions: [
        if (check.sameDay.isNotEmpty)
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.panoptoPickRecording),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.ok),
        ),
      ],
    ),
  );
  if (pick != true || !context.mounted) return null;
  final chosen = await showAppSheet<PanoptoRecording>(
    context: context,
    scrollControlled: true,
    builder: (_) =>
        _RecordingPicker(session: session, recordings: check.sameDay),
  );
  // Picked by hand: the user's own link, which looks never move.
  if (chosen != null) await repo.setRecordingUrl(session, chosen.viewerUrl);
  return null;
}

/// The course's recordings on the session's day.
class _RecordingPicker extends ConsumerWidget {
  const _RecordingPicker({required this.session, required this.recordings});

  final Occurrence session;
  final List<RecordingDetail> recordings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final fmt = Fmt.of(context);
    final today = ref.watch(todayProvider);
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(0, 8, 0, 16),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Text(
              l.panoptoPickTitle(fmt.relativeDay(session.date, today, l)),
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          for (final r in recordings)
            ListTile(
              leading: const Icon(LecIcons.recording),
              title: Text(r.recording.name),
              subtitle: Text(
                [
                  fmt.time(r.start.minute),
                  if (r.recording.group case final group?)
                    l.panoptoGroupOption(group),
                  ?r.recording.room,
                ].join(' · '),
              ),
              onTap: () => Navigator.pop(context, r.recording),
            ),
        ],
      ),
    );
  }
}
