// An older LecCheck opening a database a newer one wrote (a downgraded APK,
// an older Flatpak, the Windows setup of an older version): it must refuse
// it without writing anything, so the newer LecCheck still opens it as it
// left it.
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/core/db/app_database.dart';
import 'package:leccheck/core/db/database_file.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory dir;
  late File file;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('leccheck_newer_');
    file = File('${dir.path}/${AppDatabase.fileName}');
    // Today's database with one semester...
    final db = AppDatabase(NativeDatabase(file));
    await db
        .into(db.semesters)
        .insert(
          SemestersCompanion.insert(
            id: 'sem',
            name: 'Semester A',
            startDate: '2026-10-18',
            endDate: '2027-01-22',
          ),
        );
    await db.close();
    // ...then a newer LecCheck upgraded it: a new column, a higher version.
    final raw = sqlite3.open(file.path);
    raw.execute(
      "ALTER TABLE courses ADD COLUMN future TEXT NOT NULL DEFAULT ''",
    );
    raw.userVersion = AppDatabase.currentVersion + 1;
    raw.close();
  });

  tearDown(() => dir.delete(recursive: true));

  void expectUntouched(List<int> before) {
    final raw = sqlite3.open(file.path, mode: OpenMode.readOnly);
    try {
      expect(raw.userVersion, AppDatabase.currentVersion + 1);
      expect(raw.select('SELECT name FROM semesters').map((r) => r['name']), [
        'Semester A',
      ]);
      expect(
        raw.select(
          "SELECT 1 FROM pragma_table_info('courses') "
          "WHERE name = 'future'",
        ),
        hasLength(1),
      );
    } finally {
      raw.close();
    }
    expect(file.readAsBytesSync(), before, reason: 'not a byte changed');
  }

  test('is refused before anything is written', () async {
    final before = file.readAsBytesSync();
    final db = AppDatabase(NativeDatabase(file));
    await expectLater(
      db.select(db.semesters).get(),
      throwsA(
        isA<NewerDatabase>()
            .having((e) => e.version, 'version', AppDatabase.currentVersion + 1)
            .having(
              (e) => e.supported,
              'supported',
              AppDatabase.currentVersion,
            ),
      ),
    );
    // Every later query fails the same way: nothing reads or writes it.
    await expectLater(db.select(db.courses).get(), throwsA(anything));
    await db.close();
    expectUntouched(before);
  });

  test("is refused on drift's own isolate too, as the app opens it", () async {
    final before = file.readAsBytesSync();
    final db = AppDatabase(NativeDatabase.createInBackground(file));
    await expectLater(db.select(db.semesters).get(), throwsA(anything));
    await db.close();
    expectUntouched(before);
  });

  test('diagnose tells it from a damaged file, without changing it', () async {
    final before = file.readAsBytesSync();
    expect(await DatabaseFile.diagnose(file: file), DatabaseFault.newer);
    expectUntouched(before);
  });

  test('diagnose without a file', () async {
    expect(
      await DatabaseFile.diagnose(file: File('${dir.path}/missing.sqlite')),
      DatabaseFault.other,
    );
  });
}
