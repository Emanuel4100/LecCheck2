import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/adaptive.dart';
import '../../app/data_recovery.dart';
import '../../app/format.dart';
import '../../app/providers.dart';
import '../../app/sync_providers.dart';
import '../../core/backup/snapshot_service.dart';
import '../../core/db/database_file.dart';
import '../../core/icons/lec_icons.dart';
import '../../core/report/report_sender.dart';
import '../../l10n/gen/app_localizations.dart';
import 'snapshot_picker.dart';

/// What the database still gives: everything in it, or what it held before
/// an update that failed.
typedef _Readable = ({ReadableData? all, ReadableData? beforeUpdate});

/// Shown instead of the app when its database doesn't open
/// ([DatabaseCheck.damaged], [DatabaseCheck.failed]): it used to stay on the
/// empty splash. The best way back comes first: a repair when everything can
/// still be read, the data from before an update that failed, else the newest
/// automatic backup. When the file itself looks fine, trying again comes
/// first.
class DataRecoveryPage extends ConsumerStatefulWidget {
  const DataRecoveryPage({super.key});

  @override
  ConsumerState<DataRecoveryPage> createState() => _DataRecoveryPageState();
}

class _DataRecoveryPageState extends ConsumerState<DataRecoveryPage> {
  late Future<_Readable> _readable = _read();

  /// The last thing tried didn't work.
  bool _failed = false;

  DataRecovery get _recovery => ref.read(dataRecoveryProvider.notifier);

  Future<_Readable> _read() async {
    final all = await _recovery.readable();
    return (
      all: all,
      beforeUpdate: all == null ? await _recovery.beforeUpdate() : null,
    );
  }

  Future<void> _run(Future<void> Function() task) async {
    setState(() => _failed = false);
    try {
      await task();
    } on Object catch (e) {
      debugPrint('Recovery failed: $e');
      if (mounted) setState(() => _failed = true);
    }
    // Still here: what can be read may have changed.
    if (mounted) {
      setState(() {
        _readable = _read();
      });
    }
  }

  Future<void> _tryAgain() => _run(() async {
    await _recovery.tryAgain();
    if (mounted && ref.read(databaseCheckProvider).value != DatabaseCheck.ok) {
      setState(() => _failed = true);
    }
  });

  Future<void> _others(List<Snapshot> snapshots) async {
    final picked = await pickSnapshot(context, snapshots);
    if (picked != null) await _run(() => _recovery.startFrom(picked));
  }

  Future<void> _startEmpty() async {
    final l = AppLocalizations.of(context);
    final ok = await confirmDialog(
      context,
      title: l.recoveryStartEmptyTitle,
      body: l.recoveryStartEmptyBody,
      confirmLabel: l.recoveryStartEmpty,
      destructive: true,
    );
    if (ok) await _run(() => _recovery.startFrom(null));
  }

  Future<void> _saveCopy() => _run(() async {
    final file = await DatabaseFile.locate();
    await FilePicker.saveFile(
      fileName: 'leccheck-damaged.sqlite',
      bytes: await file.readAsBytes(),
      allowedExtensions: const ['sqlite'],
    );
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final fmt = Fmt.of(context);
    final theme = Theme.of(context);
    final busy = ref.watch(dataRecoveryProvider);
    final damaged =
        ref.watch(databaseCheckProvider).value == DatabaseCheck.damaged;
    final snapshots = ref.watch(snapshotsProvider).value ?? const <Snapshot>[];
    final hasAccount = ref.watch(attachedAccountProvider) != null;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: FutureBuilder(
              future: _readable,
              builder: (context, snap) {
                final waiting =
                    busy || snap.connectionState != ConnectionState.done;
                final readable = snap.data?.all;
                final beforeUpdate = snap.data?.beforeUpdate;
                final offersBackup = readable == null && beforeUpdate == null;
                VoidCallback? on(VoidCallback action) =>
                    waiting ? null : action;

                final retry = (label: l.recoveryTryAgain, action: _tryAgain);
                final ways = [
                  if (!damaged) retry,
                  if (readable != null)
                    (
                      label: l.recoveryRepair,
                      action: () => _run(() => _recovery.repair(readable)),
                    )
                  else if (beforeUpdate != null)
                    (
                      label: l.recoveryRestoreBeforeUpdate,
                      action: () => _run(() => _recovery.repair(beforeUpdate)),
                    )
                  else if (snapshots.isNotEmpty)
                    (
                      label: l.recoveryRestore,
                      action: () =>
                          _run(() => _recovery.startFrom(snapshots.first)),
                    ),
                  if (damaged) retry,
                ];

                return ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(24),
                  children: [
                    Icon(
                      LecIcons.warning,
                      size: 48,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      l.recoveryTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      [
                        damaged ? l.recoveryDamaged : l.recoveryFailed,
                        if (readable != null)
                          l.recoveryCanRepair
                        else if (beforeUpdate != null)
                          l.recoveryBeforeUpdate
                        else if (snapshots.isNotEmpty)
                          l.recoveryHasBackup(
                            snapshotWhen(snapshots.first, fmt),
                          ),
                        if (hasAccount) l.recoveryAccount,
                      ].join('\n\n'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge,
                    ),
                    if (_failed) ...[
                      const SizedBox(height: 12),
                      Text(
                        l.recoveryDidNotWork,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 32),
                    if (waiting) ...[
                      const LinearProgressIndicator(),
                      const SizedBox(height: 16),
                    ],
                    for (final (i, way) in ways.indexed) ...[
                      if (i == 0)
                        FilledButton(
                          onPressed: on(way.action),
                          child: Text(way.label, textAlign: TextAlign.center),
                        )
                      else
                        OutlinedButton(
                          onPressed: on(way.action),
                          child: Text(way.label, textAlign: TextAlign.center),
                        ),
                      const SizedBox(height: 8),
                    ],
                    if (snapshots.length > (offersBackup ? 1 : 0))
                      TextButton(
                        onPressed: on(() => _others(snapshots)),
                        child: Text(l.recoveryOtherBackups),
                      ),
                    TextButton(
                      onPressed: on(_startEmpty),
                      child: Text(l.recoveryStartEmpty),
                    ),
                    const Divider(height: 32),
                    TextButton.icon(
                      onPressed: on(_saveCopy),
                      icon: const Icon(LecIcons.exportData),
                      label: Text(l.recoverySaveCopy),
                    ),
                    if (ReportSender.available)
                      TextButton.icon(
                        onPressed: on(() => context.push('/report')),
                        icon: const Icon(LecIcons.warning),
                        label: Text(l.reportProblem),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
