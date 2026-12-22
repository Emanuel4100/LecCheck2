import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/adaptive.dart';
import '../../app/format.dart';
import '../../app/last_undo.dart';
import '../../app/labels.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../domain/local_date.dart';
import '../../domain/occurrence.dart';
import '../../domain/schedule_types.dart';
import '../../l10n/gen/app_localizations.dart';
import '../week/week_page.dart';

/// Whether marking [session] [status] can go ahead: Attended on a class that
/// hasn't started yet asks first, since it's almost always the wrong class
/// (another day in Week, the next class on Home). Every other mark, and a
/// class already Attended, goes ahead without asking.
Future<bool> confirmEarlyAttended(
  BuildContext context,
  WidgetRef ref,
  Occurrence session,
  AttendanceStatus? status,
) async {
  // The screens' clock (the minute clock), so a class shown as not started
  // yet asks.
  final now =
      ref.read(minuteClockProvider).value ?? ref.read(wallClockProvider)();
  if (status != AttendanceStatus.attended ||
      session.explicitStatus == AttendanceStatus.attended ||
      session.hasStarted(now)) {
    return true;
  }
  final l = AppLocalizations.of(context);
  final fmt = Fmt.of(context);
  final days = LocalDate.fromDateTime(now).daysUntil(session.date);
  return confirmDialog(
    context,
    title: l.earlyAttendedTitle,
    body: l.earlyAttendedBody(
      switch (days) {
        0 => 'today',
        1 => 'tomorrow',
        _ => 'other',
      },
      fmt.weekdayDayMonth(session.date),
      fmt.time(session.startMin),
    ),
    confirmLabel: l.earlyAttendedConfirm,
  );
}

/// Marks one session with haptic feedback and an undo snackbar (Attended on
/// a class that hasn't started asks first: [confirmEarlyAttended]). False
/// when it was left as it was.
Future<bool> markSession(
  BuildContext context,
  WidgetRef ref,
  Occurrence session,
  AttendanceStatus status, {
  VoidCallback? onUndo,
}) async {
  if (!await confirmEarlyAttended(context, ref, session, status)) return false;
  if (!context.mounted) return false;
  final repo = ref.read(repositoryProvider);
  final previous = session.explicitStatus;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final l = AppLocalizations.of(context);
  HapticFeedback.mediumImpact();
  await repo.setStatus(session, status);
  final undo = ref.read(lastUndoProvider).remember(() async {
    onUndo?.call();
    await repo.setStatus(session, previous);
  });
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(l.markedAs(status.label(l))),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(label: l.undo, onPressed: undo),
      ),
    );
  return true;
}

/// Show in Week: Week at [session]'s week and hour, with its tile pulsing.
/// Read before closing what it's opened from (a sheet's `ref` goes with it);
/// call the result once it's closed.
VoidCallback showInWeek(WidgetRef ref, Occurrence session) {
  final commands = ref.read(weekCommandsProvider);
  final router = ref.read(routerProvider);
  return () {
    commands.showSession(session);
    router.go('/week');
  };
}

/// Marks several sessions at once (e.g. "mark all attended").
Future<void> markSessions(
  BuildContext context,
  WidgetRef ref,
  List<Occurrence> sessions,
  AttendanceStatus status,
) async {
  if (sessions.isEmpty) return;
  final repo = ref.read(repositoryProvider);
  final previous = {for (final s in sessions) s: s.explicitStatus};
  final messenger = ScaffoldMessenger.maybeOf(context);
  final l = AppLocalizations.of(context);
  HapticFeedback.heavyImpact();
  await repo.setStatuses(sessions, status);
  final undo = ref.read(lastUndoProvider).remember(() async {
    for (final e in previous.entries) {
      await repo.setStatus(e.key, e.value);
    }
  });
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(l.markedManyAs(sessions.length, status.label(l))),
        action: SnackBarAction(label: l.undo, onPressed: undo),
      ),
    );
}

/// Clears the status of [sessions] (e.g. a day whose classes were all
/// canceled), with an undo snackbar.
Future<void> restoreSessions(
  BuildContext context,
  WidgetRef ref,
  List<Occurrence> sessions,
) async {
  if (sessions.isEmpty) return;
  final repo = ref.read(repositoryProvider);
  final previous = {for (final s in sessions) s: s.explicitStatus};
  final messenger = ScaffoldMessenger.maybeOf(context);
  final l = AppLocalizations.of(context);
  for (final s in sessions) {
    await repo.setStatus(s, null);
  }
  final undo = ref.read(lastUndoProvider).remember(() async {
    for (final e in previous.entries) {
      await repo.setStatus(e.key, e.value);
    }
  });
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(l.restoreDay),
        action: SnackBarAction(label: l.undo, onPressed: undo),
      ),
    );
}

/// Schemes links may open. Links can come from imported backups, so
/// anything that could open local files or other apps' screens (`file:`,
/// `content:`, `intent:`) is refused.
const _openableSchemes = {'http', 'https', 'mailto', 'tel'};

/// The link [url] as it would be opened, or null if LecCheck doesn't open
/// it. A bare email address opens the mail app; other text without a scheme
/// is a web address (`example.com`; note that `example.com:8080/x` parses
/// with the scheme `example.com`).
Uri? openableLink(String url) {
  final text = url.trim();
  final parsed = Uri.tryParse(text);
  if (parsed != null &&
      _openableSchemes.contains(parsed.scheme.toLowerCase())) {
    return parsed;
  }
  if (isEmailAddress(text)) return Uri(scheme: 'mailto', path: text);
  if (text.isEmpty || text.contains('://')) return null;
  final web = Uri.tryParse('https://$text');
  return web == null || web.host.isEmpty ? null : web;
}

/// Opens [url] in its app (the browser for web links). A link LecCheck
/// doesn't open shows a snackbar when [context] is given.
Future<void> openUrl(String url, {BuildContext? context}) async {
  final uri = openableLink(url);
  if (uri == null) {
    if (context != null && context.mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).linkNotOpened)),
      );
    }
    return;
  }
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}
