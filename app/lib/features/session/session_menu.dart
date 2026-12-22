import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/icons/lec_icons.dart';
import '../../domain/occurrence.dart';
import '../../domain/schedule_types.dart';
import '../../l10n/gen/app_localizations.dart';
import '../courses/course_actions.dart';
import 'session_actions.dart';
import 'session_sheet.dart';

enum _Choice { counts, details, link, week, course }

/// The link a session's Open link opens ([classLink]).
String? sessionLink(WidgetRef ref, Occurrence session) => classLink(
  ref.read(meetingProvider(session.meetingId)),
  ref.read(courseProvider(session.courseId)),
);

/// Right-click menu for a session (pointer devices): whether it counts,
/// details, link, Show in Week (not from Week itself: [inWeek]), course.
/// Marking is the hover ✓ / ✗, long-press and the details (the owner's
/// choice, 2026-12-22: the menu had every status).
Future<void> showSessionMenu(
  BuildContext context,
  WidgetRef ref,
  Occurrence session,
  Offset globalPosition, {
  bool inWeek = false,
}) async {
  final l = AppLocalizations.of(context);
  final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
  final link = sessionLink(ref, session);

  PopupMenuItem<_Choice> item(
    _Choice value,
    IconData icon,
    String label, {
    bool checked = false,
  }) => PopupMenuItem<_Choice>(
    value: value,
    child: Row(
      children: [
        Icon(icon, size: 20),
        const SizedBox(width: 12),
        Expanded(child: Text(label)),
        if (checked) const Icon(LecIcons.check, size: 18),
      ],
    ),
  );

  final choice = await showMenu<_Choice>(
    context: context,
    position: RelativeRect.fromRect(
      globalPosition & const Size(1, 1),
      Offset.zero & overlay.size,
    ),
    items: [
      if (!session.isCanceled)
        item(
          _Choice.counts,
          LecIcons.target,
          l.countsTowardAttendance,
          checked: !session.excluded,
        ),
      item(_Choice.details, LecIcons.info, l.details),
      if (link != null) item(_Choice.link, LecIcons.openLink, l.openLink),
      if (!inWeek) item(_Choice.week, LecIcons.week, l.showInWeek),
      item(_Choice.course, LecIcons.courses, l.goToCourse),
    ],
  );
  if (choice == null || !context.mounted) return;
  switch (choice) {
    case _Choice.counts:
      await ref
          .read(repositoryProvider)
          .setExcluded(session, excluded: !session.excluded);
    case _Choice.details:
      await showSessionSheet(context, session.id, inWeek: inWeek);
    case _Choice.link:
      await openUrl(link!, context: context);
    case _Choice.week:
      showInWeek(ref, session)();
    case _Choice.course:
      openCourse(context, ref, session.courseId);
  }
}
