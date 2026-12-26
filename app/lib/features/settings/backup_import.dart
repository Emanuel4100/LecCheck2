import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/backup/backup_service.dart';
import '../../core/backup/snapshot_service.dart';
import '../../core/db/backup_changes.dart';
import '../../core/db/schedule_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import 'backup_changes_page.dart';

/// Import backup (Settings → Data, and Welcome): reads the file, shows what
/// it would change, and imports it after an automatic backup. "Add missing"
/// never changes existing data.
Future<void> importBackup(BuildContext context, WidgetRef ref) async {
  final l = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final repo = ref.read(repositoryProvider);
  final snapshots = ref.read(snapshotServiceProvider);
  // Taken before the file window opens: on a tiling desktop it can shrink
  // LecCheck to its narrow layout, which removes what [context] was.
  final navigator = Navigator.of(context, rootNavigator: true);
  final file = await FilePicker.pickFile(
    // Linux shows it as the file window's title.
    dialogTitle: l.importData,
    allowedExtensions: const ['json'],
  );
  if (file == null) return;
  final ParsedBackup backup;
  final BackupChanges merge;
  final BackupChanges replace;
  try {
    backup = BackupService.parse(utf8.decode(await file.readAsBytes()));
    merge = await repo.previewImport(backup.tables);
    replace = await repo.previewImport(backup.tables, mode: ImportMode.replace);
  } on Object catch (e) {
    // Not JSON, or JSON of another shape (wrong types throw TypeError).
    debugPrint('Import refused: $e');
    messenger.showSnackBar(SnackBar(content: Text(l.importFailed)));
    return;
  }
  if (merge.isEmpty && replace.isEmpty) {
    messenger.showSnackBar(SnackBar(content: Text(l.importNothing)));
    return;
  }
  if (!navigator.mounted) return;
  final mode = await showImportChanges(
    navigator.context,
    merge: merge,
    replace: replace,
  );
  if (mode == null) return;
  await snapshots.take(SnapshotReason.beforeImport);
  await BackupService(repo).importParsed(backup, mode: mode);
  messenger.showSnackBar(SnackBar(content: Text(l.importDone)));
}
