// An older LecCheck started on data a newer one wrote: instead of a blank
// splash forever (the database never opens), the page that asks to update,
// with the data left as it was.
import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/app/app.dart';
import 'package:leccheck/app/providers.dart';
import 'package:leccheck/app/sync_providers.dart';
import 'package:leccheck/core/db/app_database.dart';
import 'package:leccheck/features/settings/newer_data_page.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  // ignore: invalid_use_of_visible_for_testing_member
  PackageInfo.setMockInitialValues(
    appName: 'LecCheck',
    packageName: 'com.leccheck.app',
    version: '2.3.0-beta',
    buildNumber: '39',
    buildSignature: '',
  );

  testWidgets('data from a newer LecCheck shows the page that asks to '
      'update, and stays as it was', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    // The app-support folder, with a database a newer LecCheck upgraded.
    final dir = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('leccheck_newer_app_'),
    ))!;
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/${AppDatabase.fileName}');
    await tester.runAsync(() async {
      final db = AppDatabase(NativeDatabase(file));
      await db.customSelect('SELECT 1').get();
      await db.close();
      final raw = sqlite3.open(file.path);
      raw.userVersion = AppDatabase.currentVersion + 1;
      raw.close();
    });
    final before = file.readAsBytesSync();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async =>
          call.method == 'getApplicationSupportDirectory' ? dir.path : null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        null,
      ),
    );

    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final prefs = (await tester.runAsync(
      () => SharedPreferencesWithCache.create(
        cacheOptions: const SharedPreferencesWithCacheOptions(),
      ),
    ))!;
    await tester.runAsync(() => prefs.setString('appearance.locale', 'en'));
    final db = AppDatabase(NativeDatabase(file));
    final container = ProviderContainer(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        databaseProvider.overrideWithValue(db),
        syncConfiguredProvider.overrideWithValue(false),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const LecCheckApp(),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }

    expect(container.read(databaseCheckProvider).value, DatabaseCheck.newer);
    expect(find.byType(NewerDataPage), findsOneWidget);
    expect(find.text('Update LecCheck to open your data'), findsOneWidget);
    expect(find.textContaining('than this one (2.3.0-beta)'), findsOneWidget);
    expect(find.text('Download page'), findsOneWidget);
    // Nothing was written: the newer LecCheck opens it as it left it.
    expect(file.readAsBytesSync(), before);

    // The screens behind it retry their data: closing the app stops them.
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    // Reads started on the test's clock still hold drift's lock: let both
    // clocks run until the database is closed.
    var closed = false;
    unawaited(db.close().whenComplete(() => closed = true));
    for (var i = 0; i < 50 && !closed; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
    }
    expect(closed, isTrue);
  });
}
