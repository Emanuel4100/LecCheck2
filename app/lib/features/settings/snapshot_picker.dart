import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/adaptive.dart';
import '../../app/format.dart';
import '../../app/providers.dart';
import '../../core/backup/snapshot_service.dart';
import '../../core/icons/lec_icons.dart';
import '../../domain/local_date.dart';
import '../../l10n/gen/app_localizations.dart';

/// "Sunday, January 17 · 09:30".
String snapshotWhen(Snapshot s, Fmt fmt) =>
    '${fmt.longDate(LocalDate.fromDateTime(s.takenAt))} · '
    '${fmt.time(s.takenAt.hour * 60 + s.takenAt.minute)}';

String snapshotReason(SnapshotReason reason, AppLocalizations l) =>
    switch (reason) {
      SnapshotReason.daily => l.snapshotDaily,
      SnapshotReason.beforeImport => l.snapshotImport,
      SnapshotReason.beforeRestore => l.snapshotRestore,
      SnapshotReason.beforeSignOut => l.snapshotSignOut,
      SnapshotReason.beforeAccountSwitch => l.snapshotSwitch,
      SnapshotReason.beforeSignIn => l.snapshotSignIn,
    };

/// This device's automatic backups, newest first. Reads only the folder, so
/// it works without a database.
final snapshotsProvider = FutureProvider.autoDispose<List<Snapshot>>(
  (ref) => ref.watch(snapshotServiceProvider).list(),
  retry: (_, _) => null,
);

/// Asks which of [snapshots] to go back to; null when closed.
Future<Snapshot?> pickSnapshot(
  BuildContext context,
  List<Snapshot> snapshots,
) => showAppSheet<Snapshot>(
  context: context,
  scrollControlled: true,
  builder: (context) {
    final l = AppLocalizations.of(context);
    final fmt = Fmt.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.7,
      ),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
            child: Text(
              l.snapshots,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          for (final s in snapshots)
            ListTile(
              leading: const Icon(LecIcons.history),
              title: Text(snapshotWhen(s, fmt)),
              subtitle: Text(snapshotReason(s.reason, l)),
              onTap: () => Navigator.of(context).pop(s),
            ),
        ],
      ),
    );
  },
);
