import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/labels.dart';
import '../../app/providers.dart';
import '../../app/recordings_controller.dart';
import '../../l10n/gen/app_localizations.dart';
import '../session/session_sheet.dart';

/// The links Panopto looks found in the last 7 days, newest first: from
/// "Found N new links" in Settings.
class PanoptoFoundPage extends ConsumerWidget {
  const PanoptoFoundPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final fmt = Fmt.of(context);
    final theme = Theme.of(context);
    final found = ref.watch(panoptoProvider.select((v) => v.found));
    return Scaffold(
      appBar: AppBar(title: Text(l.panoptoFoundRecently)),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: Text(
                  found.isEmpty
                      ? l.panoptoFoundRecentlyEmpty
                      : l.panoptoFoundRecentlyIntro,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              for (final e in found)
                Consumer(
                  builder: (context, ref, _) {
                    final course = ref.watch(courseProvider(e.courseId));
                    final exists =
                        ref.watch(sessionProvider(e.sessionId)) != null;
                    return ListTile(
                      leading: Icon(e.type.icon),
                      title: Text(course?.name ?? e.courseName),
                      subtitle: Text(
                        '${e.type.label(l)} · '
                        '${fmt.weekdayDayMonth(e.date)} '
                        '${fmt.time(e.startMin)}',
                      ),
                      enabled: exists,
                      onTap: exists
                          ? () => showSessionSheet(context, e.sessionId)
                          : null,
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
