import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';
import '../../app/widgets/common.dart';
import '../../core/db/backup_changes.dart';
import '../../core/db/schedule_repository.dart';
import '../../core/icons/lec_icons.dart';
import '../../l10n/gen/app_localizations.dart';

/// Shows what restoring an automatic backup changes. True when confirmed.
Future<bool> showRestoreChanges(
  BuildContext context,
  BackupChanges changes,
) async {
  final l = AppLocalizations.of(context);
  final confirmed = await _show<bool>(
    context,
    _BackupChangesPage<bool>(
      title: l.restoreSnapshotTitle,
      confirmLabel: l.recoveryRestore,
      choices: [_Choice(true, null, l.restoreSnapshotBody, changes)],
    ),
  );
  return confirmed ?? false;
}

/// Shows what importing a file changes, for each way that changes anything.
/// The way chosen, or null.
Future<ImportMode?> showImportChanges(
  BuildContext context, {
  required BackupChanges merge,
  required BackupChanges replace,
}) {
  final l = AppLocalizations.of(context);
  return _show(
    context,
    _BackupChangesPage<ImportMode>(
      title: l.importTitle,
      confirmLabel: l.importConfirm,
      choices: [
        if (!merge.isEmpty)
          _Choice(ImportMode.merge, l.importMerge, l.importMergeBody, merge),
        if (!replace.isEmpty)
          _Choice(ImportMode.replace, l.replace, l.importReplaceBody, replace),
      ],
    ),
  );
}

Future<T?> _show<T>(BuildContext context, Widget page) => Navigator.of(
  context,
  rootNavigator: true,
).push(MaterialPageRoute<T>(builder: (_) => page));

class _Choice<T> {
  const _Choice(this.value, this.label, this.body, this.changes);

  final T value;
  final String? label;
  final String body;
  final BackupChanges changes;
}

class _BackupChangesPage<T> extends StatefulWidget {
  const _BackupChangesPage({
    required this.title,
    required this.confirmLabel,
    required this.choices,
  });

  final String title;
  final String confirmLabel;
  final List<_Choice<T>> choices;

  @override
  State<_BackupChangesPage<T>> createState() => _BackupChangesPageState<T>();
}

class _BackupChangesPageState<T> extends State<_BackupChangesPage<T>> {
  var _index = 0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final choice = widget.choices[_index];
    final changes = choice.changes;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              if (widget.choices.length > 1)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: [
                      for (final (i, c) in widget.choices.indexed)
                        ButtonSegment(value: i, label: Text(c.label!)),
                    ],
                    selected: {_index},
                    onSelectionChanged: (s) =>
                        setState(() => _index = s.single),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Text(
                  [
                    choice.body,
                    if (changes.skipped > 0) l.importSkipped(changes.skipped),
                  ].join('\n\n'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              // What goes away first: it's what a student would regret.
              for (final (kind, title) in [
                (ChangeKind.removed, l.changesRemoved),
                (ChangeKind.changed, l.changesChanged),
                (ChangeKind.added, l.changesAdded),
              ])
                ..._section(context, changes, kind, title),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        // As wide as the list, so the buttons end where it does.
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              // Under each other when large text needs the room.
              child: OverflowBar(
                alignment: MainAxisAlignment.end,
                overflowAlignment: OverflowBarAlignment.end,
                spacing: 8,
                overflowSpacing: 4,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l.cancel),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(choice.value),
                    child: Text(widget.confirmLabel),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _section(
    BuildContext context,
    BackupChanges changes,
    ChangeKind kind,
    String title,
  ) {
    final l = AppLocalizations.of(context);
    final colors = CourseColors.of(context);
    // Which semester, only when it could be more than one.
    final several = {for (final c in changes.courses) c.semester}.length > 1;
    final tiles = [
      for (final s in changes.semesters)
        if (s.kind == kind)
          ListTile(
            leading: const Icon(LecIcons.semester),
            title: Text(s.name),
            subtitle: Text(l.semesterSection),
          ),
      for (final c in changes.courses)
        if (c.kind == kind)
          ListTile(
            leading: Icon(
              LecIcons.courses,
              color: colors.tone(c.colorKey).accent,
            ),
            title: Text(c.name),
            subtitle: switch ([
              if (several) c.semester,
              if (c.marks > 0) l.changesMarks(c.marks),
              if (c.meetings > 0) l.timetableMeetings(c.meetings),
              if (c.classDetails > 0) l.changesClassDetails(c.classDetails),
              if (c.details && kind == ChangeKind.changed)
                l.changesCourseDetails,
            ]) {
              [] => null,
              final parts => Text(parts.join(' · ')),
            },
          ),
      if (kind == ChangeKind.changed && changes.noClassDays)
        ListTile(
          leading: const Icon(LecIcons.date),
          title: Text(l.noClassDays),
        ),
      if (kind == ChangeKind.changed && changes.settings)
        ListTile(
          leading: const Icon(LecIcons.settings),
          title: Text(l.settings),
        ),
    ];
    return tiles.isEmpty ? const [] : [SectionHeader(title: title), ...tiles];
  }
}
