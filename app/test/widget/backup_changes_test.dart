// Restoring an automatic backup and importing a file: the page that shows
// what will change first.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:file_picker/file_picker.dart';
// ignore: depend_on_referenced_packages
import 'package:file_picker_platform_interface/file_picker_platform_interface.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/app/app.dart';
import 'package:leccheck/app/providers.dart';
import 'package:leccheck/app/router.dart';
import 'package:leccheck/core/backup/backup_service.dart';
import 'package:leccheck/core/backup/snapshot_service.dart';
import 'package:leccheck/core/db/app_database.dart';
import 'package:leccheck/core/db/backup_changes.dart';
import 'package:leccheck/core/db/schedule_repository.dart';
import 'package:leccheck/domain/local_date.dart';
import 'package:leccheck/domain/schedule_types.dart';
import 'package:leccheck/features/settings/backup_changes_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// Answers "Import backup" with [file], after [before].
class _Picker extends FilePickerPlatform {
  _Picker(this.file, this.before);

  final PlatformFile file;
  final Future<void> Function() before;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    expect(dialogTitle, 'Import backup');
    await before();
    return file;
  }
}

final class _File extends PlatformFile {
  _File(this.bytes);

  final Uint8List bytes;

  @override
  String get name => 'backup.json';
  @override
  Uri get uri => Uri.file('/backup.json');
  @override
  int? lengthSync() => bytes.length;
  @override
  Future<int?> length() async => bytes.length;
  @override
  Future<Uint8List> readAsBytes() async => bytes;
  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(bytes);
  // The rest (xFile) isn't used here.
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  late ScheduleRepository repo;
  late SnapshotService snapshots;
  late ProviderContainer container;

  Future<void> course(String id, String name) => repo.saveCourse(
    CourseInfo(id: id, semesterId: 'sem', name: name),
    meetings: const [],
    requirements: const [],
  );

  Future<List<String>> names(WidgetTester tester) async =>
      (await tester.runAsync(() async {
        final data = await repo.loadSemesterData('sem');
        return [for (final c in data!.courses) c.name];
      }))!;

  Future<void> pump(WidgetTester tester) async {
    // ignore: invalid_use_of_visible_for_testing_member
    PackageInfo.setMockInitialValues(
      appName: 'LecCheck',
      packageName: 'com.leccheck.app',
      version: '2.0.0',
      buildNumber: '12',
      buildSignature: '',
    );
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(),
    );
    await prefs.setString('appearance.locale', 'en');
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    repo = ScheduleRepository(db);
    final dir = Directory.systemTemp.createTempSync('backup_changes');
    addTearDown(() => dir.deleteSync(recursive: true));
    await tester.runAsync(() async {
      // Made here: its queue would wait on the test's fake time otherwise.
      snapshots = SnapshotService(repo, () async => dir);
      await repo.saveSemester(
        SemesterInfo(
          id: 'sem',
          name: 'Semester A',
          start: LocalDate.parse('2026-10-18'),
          end: LocalDate.parse('2027-01-22'),
        ),
      );
      await course('c1', 'Calculus');
      await snapshots.take(SnapshotReason.beforeImport);
    });
    container = ProviderContainer(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        databaseProvider.overrideWithValue(db),
        snapshotServiceProvider.overrideWithValue(snapshots),
        minuteClockProvider.overrideWith(
          (ref) => Stream.value(DateTime(2026, 11, 10, 12)),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const LecCheckApp(),
      ),
    );
    await _settle(tester);
  }

  Future<void> tapRestore(WidgetTester tester) async {
    container.read(routerProvider).go('/settings');
    await _settle(tester);
    final row = find.text('Automatic backups');
    if (row.evaluate().isEmpty) {
      // Phones: Settings' sections are pages of their own.
      await tester.scrollUntilVisible(
        find.text('Data'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Data'));
      await _settle(tester);
    }
    await tester.ensureVisible(row);
    await tester.tap(row);
    await _settle(tester);
    await tester.tap(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Before import'),
        matching: find.widgetWithText(TextButton, 'Restore'),
      ),
    );
    await _settle(tester);
  }

  testWidgets('restoring shows the changes, and only then restores', (
    tester,
  ) async {
    await pump(tester);
    await tester.runAsync(() => course('c2', 'Logic'));
    await tapRestore(tester);
    expect(find.text('Will be removed'), findsOneWidget);
    expect(find.text('Logic'), findsOneWidget);
    expect(find.text('Will change'), findsNothing);

    await tester.tap(find.text('Cancel'));
    await _settle(tester);
    expect(await names(tester), ['Calculus', 'Logic']);

    await tester.tap(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Before import'),
        matching: find.widgetWithText(TextButton, 'Restore'),
      ),
    );
    await _settle(tester);
    await tester.tap(find.byType(FilledButton));
    // A backup is written first, with real I/O.
    for (var i = 0; i < 20 && find.text('Restored').evaluate().isEmpty; i++) {
      await _settle(tester);
    }
    expect(await names(tester), ['Calculus']);
    expect(find.text('Restored'), findsOneWidget);
  });

  testWidgets('large text on a small phone fits', (tester) async {
    await pump(tester);
    tester.view.physicalSize = const Size(320, 568) * 2.6;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final changes = BackupChanges(
      courses: [
        for (final kind in ChangeKind.values)
          CourseChange(
            kind: kind,
            name: 'Introduction to Computer Science',
            semester: 'A',
            colorKey: 'sky',
            details: true,
            meetings: 2,
            marks: 14,
            classDetails: 3,
          ),
      ],
      noClassDays: true,
      settings: true,
      skipped: 2,
    );
    unawaited(
      showImportChanges(
        tester.element(find.byType(Scaffold).first),
        merge: changes,
        replace: changes,
      ),
    );
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.widgetWithText(FilledButton, 'Import'), findsOneWidget);
  });

  testWidgets('an import survives the window changing size meanwhile', (
    tester,
  ) async {
    await pump(tester);
    // Wide: Settings shows its sections beside each other. The system's file
    // window then takes half the screen, as on a tiling desktop.
    tester.view.physicalSize = const Size(1440, 900) * 2.6;
    await _settle(tester);
    // One step at a time: the app's own reads finish on the test's fake time.
    Future<T> step<T>(Future<T> Function() work) async {
      final result = await tester.runAsync(work);
      await _settle(tester);
      return result as T;
    }

    final json = await step(BackupService(repo).exportJson);
    final tables = (jsonDecode(json) as Map)['tables'] as Map;
    final courses = tables['courses'] as List;
    courses.add({...courses.single as Map, 'id': 'c2', 'name': 'Logic'});
    final backup = utf8.encode(
      jsonEncode({
        'format': BackupService.format,
        'version': BackupService.version,
        'tables': tables,
      }),
    );
    final real = FilePickerPlatform.instance;
    addTearDown(() => FilePickerPlatform.instance = real);
    final closed = Completer<void>();
    FilePickerPlatform.instance = _Picker(_File(backup), () => closed.future);

    container.read(routerProvider).go('/settings');
    await _settle(tester);
    await tester.tap(find.text('Data'));
    await _settle(tester);
    await tester.tap(find.text('Import backup'));
    await _settle(tester);
    tester.view.physicalSize = const Size(700, 900) * 2.6;
    await _settle(tester);
    closed.complete();
    await _settle(tester);
    expect(find.text('Import this backup?'), findsOneWidget);
    expect(find.text('Logic'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    // (Not by reading the data: that would wait for the import's own lock.)
    for (var i = 0; i < 20 && find.text('Imported').evaluate().isEmpty; i++) {
      await _settle(tester);
    }
    expect(await names(tester), ['Calculus', 'Logic']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a backup that changes nothing says so', (tester) async {
    await pump(tester);
    await tapRestore(tester);
    expect(
      find.text('Your data is already the same as in this backup.'),
      findsOneWidget,
    );
    expect(find.text('Will be removed'), findsNothing);
  });

  testWidgets("a backup that can't be read says so", (tester) async {
    await pump(tester);
    await tester.runAsync(() async {
      final saved = (await snapshots.list()).single;
      await saved.file.writeAsBytes([1, 2, 3]);
    });
    await tapRestore(tester);
    expect(find.textContaining("This backup can't be read"), findsOneWidget);
    expect(await names(tester), ['Calculus']);
  });

  testWidgets('an import shows each way, and returns the one chosen', (
    tester,
  ) async {
    await pump(tester);
    CourseChange change(ChangeKind kind, String name) =>
        CourseChange(kind: kind, name: name, semester: 'A', colorKey: 'sky');
    final merge = BackupChanges(courses: [change(ChangeKind.added, 'Physics')]);
    final replace = BackupChanges(
      courses: [
        change(ChangeKind.added, 'Physics'),
        change(ChangeKind.changed, 'Algebra'),
      ],
    );
    Future<Future<ImportMode?>> open({required BackupChanges merge}) async {
      final result = showImportChanges(
        tester.element(find.byType(Scaffold).first),
        merge: merge,
        replace: replace,
      );
      await _settle(tester);
      return result;
    }

    var result = await open(merge: merge);
    expect(find.text('Algebra'), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await _settle(tester);
    expect(await result, ImportMode.merge);

    result = await open(merge: merge);
    await tester.tap(find.text('Replace'));
    await _settle(tester);
    expect(find.text('Algebra'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await _settle(tester);
    expect(await result, ImportMode.replace);

    // Nothing to add: only replacing is offered, and said.
    result = await open(merge: const BackupChanges());
    expect(find.text('Add missing'), findsNothing);
    expect(find.textContaining('Overwrites your versions'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await _settle(tester);
    expect(await result, isNull);
  });
}
