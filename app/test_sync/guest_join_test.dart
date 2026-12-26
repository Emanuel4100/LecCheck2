// A guest's data moving into an account: the app's real sign-in, database
// file and sync, against a real local server.
//
//   cd server && npx wrangler dev --port 8787     (with DEV_AUTH=1 in .dev.vars)
//   cd app && flutter test test_sync/guest_join_test.dart \
//     --dart-define=API_BASE_URL=http://localhost:8787
//
// Beyond the ordinary ways, it closes the app at every single step of a
// sign-in (each database statement and each saved setting), opens it again
// and carries on as a person would: nothing may be lost or land in the wrong
// account, wherever it stopped.
// ignore_for_file: invalid_use_of_visible_for_testing_member (a test)
import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart'
    hide isNotNull, isNull; // the matchers of flutter_test
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:leccheck/app/providers.dart';
import 'package:leccheck/app/sync_providers.dart';
import 'package:leccheck/core/auth/auth_service.dart';
import 'package:leccheck/core/backup/snapshot_service.dart';
import 'package:leccheck/core/db/app_database.dart';
import 'package:leccheck/core/db/schedule_repository.dart';
import 'package:leccheck/core/sync/sync_config.dart';
import 'package:leccheck/core/sync/sync_engine.dart';
import 'package:leccheck/domain/local_date.dart';
import 'package:leccheck/domain/schedule_types.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';
import 'package:sqlite3/sqlite3.dart' as sql;

import '../test/core/fake_vault.dart' show MemoryStorage;
import 'devices.dart';
import 'random_sync.dart' show Cut, Line;

/// `table/id` → the row's fields.
typedef Rows = Map<String, Map<String, Object?>>;

/// How long the running app lives: it stops for good, in the middle of
/// whatever it was doing, after [stepsLeft] more steps.
class Life extends QueryInterceptor {
  int? stepsLeft;
  int steps = 0;
  final _died = Completer<void>();

  Future<void> get died => _died.future;
  bool get isOver => _died.isCompleted;

  void end() {
    if (!isOver) _died.complete();
  }

  Future<void> step() async {
    if (!isOver) {
      steps++;
      final left = stepsLeft;
      if (left == null) return;
      stepsLeft = left - 1;
      if (left > 0) return;
      end();
    }
    return Completer<void>().future; // a closed app does nothing more
  }

  @override
  Future<void> commitTransaction(TransactionExecutor inner) async {
    await step();
    await super.commitTransaction(inner);
  }

  @override
  Future<void> runBatched(
    QueryExecutor executor,
    BatchedStatements statements,
  ) async {
    await step();
    await super.runBatched(executor, statements);
  }

  @override
  Future<void> runCustom(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    await step();
    await super.runCustom(executor, statement, args);
  }

  @override
  Future<int> runInsert(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    await step();
    return super.runInsert(executor, statement, args);
  }

  @override
  Future<int> runDelete(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    await step();
    return super.runDelete(executor, statement, args);
  }

  @override
  Future<int> runUpdate(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    await step();
    return super.runUpdate(executor, statement, args);
  }

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    await step();
    return super.runSelect(executor, statement, args);
  }
}

/// The settings on the device; saving which account the data belongs to is
/// a step of the app too.
base class _Settings extends InMemorySharedPreferencesAsync {
  _Settings() : super.empty();

  late Life life;

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) async {
    if (key == 'sync.userId') await life.step();
    return super.setString(key, value, options);
  }

  @override
  Future<bool> clear(
    ClearPreferencesParameters parameters,
    SharedPreferencesOptions options,
  ) async {
    if (parameters.filter.allowList?.contains('sync.userId') ?? false) {
      await life.step();
    }
    return super.clear(parameters, options);
  }
}

/// A device with LecCheck installed: its files, settings and saved sign-in
/// stay when the app is closed.
class Phone {
  Phone._(this._dir);

  final Directory _dir;
  final _settings = _Settings();
  final _keyring = MemoryStorage();

  // The running app.
  late Life life;
  late Line line;
  late sql.Database _file;
  late AppDatabase db;
  late ProviderContainer app;
  bool _running = false;

  bool _online = true;

  /// The internet goes before the next request to this path.
  String? goesAt;

  /// The questions sign-in asked.
  final asked = <String>[];

  static Future<Phone> create() async {
    final phone = Phone._(await Directory.systemTemp.createTemp('guest_join'));
    addTearDown(() async {
      await phone.close();
      await phone._dir.delete(recursive: true);
    });
    await phone.open();
    return phone;
  }

  ScheduleRepository get repo => app.read(repositoryProvider);
  AuthController get auth => app.read(authProvider.notifier);
  bool get signedIn => app.read(authProvider).value != null;
  String? get attached => app.read(attachedAccountProvider);
  Directory get _snapshots => Directory('${_dir.path}/snapshots');

  Future<void> open() async {
    _settings.life = life = Life();
    SharedPreferencesAsyncPlatform.instance = _settings;
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(),
    );
    line = await Line.open()
      ..online = _online;
    _file = sql.sqlite3.open('${_dir.path}/leccheck.sqlite');
    db = AppDatabase(
      NativeDatabase.opened(
        _file,
        closeUnderlyingOnClose: false,
      ).interceptWith(life),
    );
    app = ProviderContainer(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        databaseProvider.overrideWithValue(db),
        authServiceProvider.overrideWithValue(
          AuthService(storage: _keyring, client: _Internet(this)),
        ),
        syncSocketProvider.overrideWithValue(line.uri),
        snapshotServiceProvider.overrideWith(
          (ref) => SnapshotService(
            ref.watch(repositoryProvider),
            () async => _snapshots,
          ),
        ),
      ],
    );
    _running = true;
    app
      ..listen(databaseCheckProvider, (_, _) {})
      ..listen(authProvider, (_, _) {})
      ..listen(syncEngineProvider, (_, _) {})
      ..listen(restoreProvider, (_, _) {});
    await app.read(databaseCheckProvider.future);
    await app.read(authProvider.future);
  }

  /// Closes the app on the spot, as when the system stops it: what it was
  /// writing is not finished.
  Future<void> close() async {
    if (!_running) return;
    _running = false;
    life.end();
    await line.close();
    app.dispose();
    if (!_file.autocommit) _file.execute('ROLLBACK');
    _file.close();
  }

  Future<void> reopen() async {
    await close();
    await open();
  }

  Future<void> goOffline() async {
    _online = false;
    await line.goOffline();
  }

  /// Back online; the app would try again by itself within a minute.
  void goOnline() {
    _online = true;
    line.online = true;
    unawaited(app.read(syncEngineProvider)?.syncNow());
  }

  Future<SignInResult> signIn(
    String account, {
    JoinChoice? join,
    bool replace = true,
    bool bringBack = false,
  }) => auth.signIn(
    devName: account,
    confirmReplace: () async {
      asked.add('replace');
      return replace;
    },
    chooseJoin: (account, local) async {
      asked.add('join ${account.semesters}+$local');
      return join;
    },
    offerRestore: (_) async {
      asked.add('bring back');
      return bringBack;
    },
  );

  Future<int> waiting() async => (await db.select(db.outbox).get()).length;

  Future<bool> isSynced() async =>
      app.read(syncEngineProvider)?.state.phase == SyncPhase.synced &&
      await waiting() == 0;

  Future<void> synced() => eventually(isSynced, 'the phone is synced');

  Future<Rows> rows() => rowsOf(repo);

  /// What the newest automatic backup taken for [reason] holds.
  Future<Rows> backup(SnapshotReason reason) async {
    final service = SnapshotService(repo, () async => _snapshots);
    final taken = (await service.list()).where((s) => s.reason == reason);
    if (taken.isEmpty) return const {};
    return _byKey((await SnapshotService.read(taken.first)).tables);
  }
}

class _Internet extends http.BaseClient {
  _Internet(this.phone);
  final Phone phone;
  final _http = http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.url.path == phone.goesAt) {
      phone.goesAt = null;
      await phone.goOffline();
    }
    if (!phone._online) throw http.ClientException('offline', request.url);
    return _http.send(request);
  }
}

Rows _byKey(Map<String, List<Map<String, Object?>>> tables) => {
  for (final MapEntry(key: table, value: rows) in tables.entries)
    for (final row in rows)
      if (row['deleted'] != true) '$table/${row['id']}': row,
};

Future<Rows> rowsOf(ScheduleRepository repo) async =>
    _byKey(await repo.exportRows());

/// What [account] holds: everything a new device gets from it.
Future<Rows> accountRows(String account) async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final device = await Device.create('freshdevice00001');
  device.connect(await devLogin(account));
  await device.engine!.states.firstWhere((s) => s.phase == SyncPhase.synced);
  final rows = await rowsOf(device.repo);
  await device.disconnect();
  await device.db.close();
  return rows;
}

final _day = LocalDate.parse('2026-10-19'); // a Monday

/// A semester with something in every table and most fields; [id] keeps two
/// of them apart.
Future<void> fill(ScheduleRepository repo, String id) async {
  await repo.saveSemester(
    SemesterInfo(
      id: '$id-sem',
      name: 'Semester $id',
      start: LocalDate.parse('2026-10-18'),
      end: LocalDate.parse('2027-01-22'),
      visibleDays: const {7, 1, 2, 3, 4},
    ),
  );
  for (final course in ['math', 'art']) {
    await repo.saveCourse(
      CourseInfo(
        id: '$id-$course',
        semesterId: '$id-sem',
        name: 'חדו״א $course',
        shortName: course,
        code: '80131',
        lecturer: 'Dana',
        colorKey: 'rose',
        website: 'https://example.com',
        notes: 'Room 4, $id',
        links: const [NamedLink(title: 'Zoom', url: 'https://zoom.example')],
        sortOrder: 2,
        contacts: const [CourseContact(name: 'Dana', email: 'd@example.com')],
      ),
      meetings: [
        MeetingRule(
          id: '$id-$course-lecture',
          courseId: '$id-$course',
          type: SessionType.lecture,
          kind: MeetingKind.weekly,
          weekday: 1,
          startMin: 600,
          endMin: 690,
          location: 'Levi 1',
          notRecorded: course == 'art',
        ),
        MeetingRule(
          id: '$id-$course-once',
          courseId: '$id-$course',
          type: SessionType.lecture,
          kind: MeetingKind.once,
          date: _day.addDays(3),
          startMin: 720,
          endMin: 800,
        ),
      ],
      requirements: [
        AttendanceRequirement(
          id: '$id-$course-req',
          courseId: '$id-$course',
          minPercent: 80,
          recordingsCount: true,
        ),
      ],
    );
  }
  await repo.setPanoptoGroup('$id-math-lecture', 'ו');
  await repo.saveNoClassRange(
    NoClassRange(
      id: '$id-break',
      semesterId: '$id-sem',
      start: LocalDate.parse('2026-12-06'),
      end: LocalDate.parse('2026-12-12'),
      label: 'Hanukkah',
    ),
  );
  await mark(repo, id, 0, AttendanceStatus.attended);
  await mark(repo, id, 1, AttendanceStatus.missed);
  final sessions = (await repo.loadWindow(
    _day,
    _day.addDays(30),
  )).index.all.where((s) => s.meetingId == '$id-math-lecture').toList();
  await repo.setSessionNotes(sessions[0], 'Bring the $id formula sheet');
  await repo.setSessionSubject(sessions[0], 'Chapter 3');
  await repo.setRecordingUrl(sessions[1], 'https://example.com/$id');
  await repo.setExcluded(sessions[2], excluded: true);
  await repo.setMeetingNumbers(false);
}

Future<void> mark(
  ScheduleRepository repo,
  String id,
  int week,
  AttendanceStatus? status,
) => repo.setStatusFor(
  meetingId: '$id-math-lecture',
  originalDate: _day.addDays(7 * week),
  status: status,
);

String markKey(String id, int week) =>
    'session_overrides/${sessionId('$id-math-lecture', _day.addDays(7 * week))}';

var _accounts = 0;
String newAccount() =>
    'join-${DateTime.now().microsecondsSinceEpoch}-${_accounts++}';

/// An account that another device already filled ([fill] with `acc`).
Future<(String, Rows)> accountWithData() async {
  final account = newAccount();
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final laptop = await Device.create('laptop0000000001');
  await fill(laptop.repo, 'acc');
  laptop.connect(await devLogin(account));
  await eventually(
    () async => (await laptop.db.select(laptop.db.outbox).get()).isEmpty,
    'the account has its data',
  );
  final rows = await rowsOf(laptop.repo);
  await laptop.disconnect();
  await laptop.db.close();
  return (account, rows);
}

void expectRows(Rows actual, Rows expected, String what) {
  expect(actual.keys.toSet(), expected.keys.toSet(), reason: what);
  for (final MapEntry(:key, :value) in expected.entries) {
    expect(actual[key], value, reason: '$what: $key');
  }
}

/// Runs [act] on a new phone, closing the app at its first step; then on
/// another one at its second step, and so on, until it gets to the end (a
/// few phones at a time). After each, the app is opened again and [check]
/// carries on as a person would.
Future<void> closedAtEveryStep({
  required Future<Object?> Function(Phone phone) prepare,
  required Future<void> Function(Phone phone, Object? prepared) act,
  required Future<void> Function(Phone phone, Object? prepared) check,
}) async {
  var next = 0;
  int? steps;

  /// Whether [act] got to its end before [step].
  Future<bool> closedAt(int step) async {
    final phone = await Phone.create();
    final prepared = await prepare(phone);
    phone.life.stepsLeft = step;
    final finished = await Future.any([
      act(phone, prepared).then((_) => true),
      phone.life.died.then((_) => false),
    ]);
    phone.life.stepsLeft = null;
    try {
      await phone.reopen();
      await check(phone, prepared);
    } on Object {
      printOnFailure('Closed at step $step');
      rethrow;
    }
    await phone.close();
    return finished;
  }

  Future<void> worker() async {
    while (steps == null) {
      final step = next++;
      expect(step, lessThan(1500), reason: 'it never gets to the end');
      if (await closedAt(step)) steps ??= step;
    }
  }

  await Future.wait([for (var i = 0; i < 4; i++) worker()]);
  expect(steps, greaterThan(10));
  debugPrint('Closed at each of about $steps steps');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(() {
    // The test binding answers every request with 400.
    HttpOverrides.global = null;
    AuthController.retryWaits = const [Duration.zero];
    if (!SyncConfig.enabled) {
      fail('Run with --dart-define=API_BASE_URL=http://localhost:8787');
    }
  });

  test('an empty account gets everything the guest made', () async {
    final phone = await Phone.create();
    await fill(phone.repo, 'guest');
    final made = await phone.rows();
    final account = newAccount();
    expect(await phone.signIn(account), SignInResult.joined);
    expect(phone.asked, isEmpty);
    await phone.synced();
    expectRows(await phone.rows(), made, 'the phone');
    expectRows(await accountRows(account), made, 'the account');
  });

  test('"Keep both" puts both on both sides', () async {
    final (account, theirs) = await accountWithData();
    final phone = await Phone.create();
    await fill(phone.repo, 'guest');
    final made = await phone.rows();
    expect(
      await phone.signIn(account, join: JoinChoice.keepBoth),
      SignInResult.joined,
    );
    expect(phone.asked, ['join 1+1']);
    await phone.synced();
    final both = {...made, ...theirs};
    expectRows(await phone.rows(), both, 'the phone');
    expectRows(await accountRows(account), both, 'the account');
    await eventually(
      () async => phone.app.read(semesterChoiceProvider),
      'asked which semester to open',
    );
  });

  test('"Keep both" with the same course on both sides: the account\'s '
      'version stays, and a backup has the guest\'s', () async {
    final (account, theirs) = await accountWithData();
    final phone = await Phone.create();
    // From a backup file of the account's data, then changed here.
    await fill(phone.repo, 'acc');
    await mark(phone.repo, 'acc', 0, AttendanceStatus.missed);
    await mark(phone.repo, 'acc', 5, AttendanceStatus.attended);
    final made = await phone.rows();
    await phone.signIn(account, join: JoinChoice.keepBoth);
    await phone.synced();
    final both = {...made, ...theirs};
    expectRows(await phone.rows(), both, 'the phone');
    expectRows(await accountRows(account), both, 'the account');
    expectRows(
      await phone.backup(SnapshotReason.beforeSignIn),
      made,
      'the backup',
    );
  });

  test('"Use my account\'s" uploads nothing and keeps a backup', () async {
    final (account, theirs) = await accountWithData();
    final phone = await Phone.create();
    await fill(phone.repo, 'guest');
    final made = await phone.rows();
    expect(
      await phone.signIn(account, join: JoinChoice.useAccount),
      SignInResult.restoring,
    );
    await phone.synced();
    expectRows(await phone.rows(), theirs, 'the phone');
    expectRows(await accountRows(account), theirs, 'the account');
    expectRows(
      await phone.backup(SnapshotReason.beforeSignIn),
      made,
      'the backup',
    );
  });

  test('Cancel changes nothing on either side', () async {
    final (account, theirs) = await accountWithData();
    final phone = await Phone.create();
    await fill(phone.repo, 'guest');
    final made = await phone.rows();
    expect(await phone.signIn(account), SignInResult.cancelled);
    await phone.reopen();
    expect(phone.signedIn, isFalse);
    expect(phone.attached, isNull);
    expect(await phone.waiting(), 0);
    expectRows(await phone.rows(), made, 'the phone');
    expectRows(await accountRows(account), theirs, 'the account');
  });

  group('no internet', () {
    test('at sign-in: it fails and changes nothing', () async {
      final phone = await Phone.create();
      await fill(phone.repo, 'guest');
      final made = await phone.rows();
      final account = newAccount();
      await phone.goOffline();
      await expectLater(phone.signIn(account), throwsA(anything));
      expect(phone.signedIn, isFalse);
      expect(phone.attached, isNull);
      expect(await phone.waiting(), 0);
      expectRows(await phone.rows(), made, 'the phone');

      phone.goOnline();
      await phone.signIn(account);
      await phone.synced();
      expectRows(await accountRows(account), made, 'the account');
    });

    test('from just after it: works offline, and everything arrives later, '
        'also after closing the app', () async {
      final (account, theirs) = await accountWithData();
      final phone = await Phone.create();
      await fill(phone.repo, 'guest');
      // The question can't be asked, so both are kept.
      phone.goesAt = '/v1/account/summary';
      expect(await phone.signIn(account), SignInResult.joined);
      await mark(phone.repo, 'guest', 0, AttendanceStatus.skipped);
      await phone.reopen();
      expect(phone.signedIn, isTrue);
      await mark(phone.repo, 'guest', 7, AttendanceStatus.attended);
      await phone.repo.deleteCourse('guest-art');
      final made = await phone.rows();
      expect(made[markKey('guest', 0)]!['status'], 'skipped');

      phone.goOnline();
      await phone.synced();
      final both = {...made, ...theirs};
      expectRows(await phone.rows(), both, 'the phone');
      expectRows(await accountRows(account), both, 'the account');
    });
  });

  group('the connection is lost halfway through the upload', () {
    /// Marks enough classes for three messages to the server.
    Future<Rows> fillMuch(Phone phone) async {
      await fill(phone.repo, 'guest');
      await phone.repo.importRows({
        'session_overrides': [
          for (var i = 0; i < 1300; i++)
            {
              'id': 'guest-old_$i',
              'meetingId': 'guest-old',
              'originalDate': _day.addDays(-i).toIso(),
              'status': i.isEven ? 'attended' : 'missed',
              'notes': 'class $i',
              'excluded': false,
              'subject': '',
            },
        ],
      });
      return phone.rows();
    }

    for (final cut in [Cut.beforePush, Cut.beforeAnswer, Cut.beforeAnything]) {
      for (final closed in [false, true]) {
        test('${cut.text}${closed ? ', and the app is closed' : ''}', () async {
          final (account, theirs) = await accountWithData();
          final phone = await Phone.create();
          final made = await fillMuch(phone);
          await phone.signIn(account, join: JoinChoice.keepBoth);
          final total = await phone.waiting();
          expect(total, greaterThan(1300));
          await eventually(
            () async => await phone.waiting() < total,
            'the first part arrived',
          );
          await phone.line.arm(cut);
          phone._online = false;
          expect(await phone.waiting(), greaterThan(0));
          if (closed) await phone.reopen();
          phone.goOnline();
          await phone.synced();
          final both = {...made, ...theirs};
          expectRows(await phone.rows(), both, 'the phone');
          expectRows(await accountRows(account), both, 'the account');
        });
      }
    }
  });

  group('the app is closed at any step', () {
    Future<void> signInAndSync(
      Phone phone,
      String account, {
      JoinChoice? join,
      bool bringBack = false,
    }) async {
      await phone.signIn(account, join: join, bringBack: bringBack);
      await phone.synced();
    }

    test('of joining an empty account', () async {
      await closedAtEveryStep(
        prepare: (phone) async {
          await fill(phone.repo, 'guest');
          return (newAccount(), await phone.rows());
        },
        act: (phone, prepared) =>
            signInAndSync(phone, (prepared! as (String, Rows)).$1),
        check: (phone, prepared) async {
          final (account, made) = prepared! as (String, Rows);
          if (!phone.signedIn) await phone.signIn(account);
          await phone.synced();
          expectRows(await phone.rows(), made, 'the phone');
          expectRows(await accountRows(account), made, 'the account');
        },
      );
    }, timeout: const Timeout(Duration(minutes: 10)));

    test('of "Keep both"', () async {
      await closedAtEveryStep(
        prepare: (phone) async {
          final (account, theirs) = await accountWithData();
          await fill(phone.repo, 'guest');
          return (account, {...await phone.rows(), ...theirs});
        },
        act: (phone, prepared) => signInAndSync(
          phone,
          (prepared! as (String, Rows)).$1,
          join: JoinChoice.keepBoth,
        ),
        check: (phone, prepared) async {
          final (account, both) = prepared! as (String, Rows);
          if (!phone.signedIn) {
            await phone.signIn(account, join: JoinChoice.keepBoth);
          }
          await phone.synced();
          expectRows(await phone.rows(), both, 'the phone');
          expectRows(await accountRows(account), both, 'the account');
        },
      );
    }, timeout: const Timeout(Duration(minutes: 10)));

    test('of "Use my account\'s"', () async {
      await closedAtEveryStep(
        prepare: (phone) async {
          final (account, theirs) = await accountWithData();
          await fill(phone.repo, 'guest');
          return (account, theirs, await phone.rows());
        },
        act: (phone, prepared) => signInAndSync(
          phone,
          (prepared! as (String, Rows, Rows)).$1,
          join: JoinChoice.useAccount,
        ),
        check: (phone, prepared) async {
          final (account, theirs, made) = prepared! as (String, Rows, Rows);
          if (!phone.signedIn) {
            await phone.signIn(account, join: JoinChoice.useAccount);
          }
          await phone.synced();
          expectRows(await phone.rows(), theirs, 'the phone');
          expectRows(await accountRows(account), theirs, 'the account');
          expectRows(
            await phone.backup(SnapshotReason.beforeSignIn),
            made,
            'the backup',
          );
        },
      );
    }, timeout: const Timeout(Duration(minutes: 10)));

    test('of switching to another account', () async {
      await closedAtEveryStep(
        prepare: (phone) async {
          final first = newAccount();
          await fill(phone.repo, 'first');
          await signInAndSync(phone, first);
          await phone.auth.signOut(SignOutMode.keepData);
          // Not synced: only this device has it.
          await mark(phone.repo, 'first', 6, AttendanceStatus.attended);
          final (second, theirs) = await accountWithData();
          return (first, second, theirs, await phone.rows());
        },
        act: (phone, prepared) => signInAndSync(
          phone,
          (prepared! as (String, String, Rows, Rows)).$2,
        ),
        check: (phone, prepared) async {
          final (first, second, theirs, made) =
              prepared! as (String, String, Rows, Rows);
          if (!phone.signedIn) {
            await phone.signIn(second, join: JoinChoice.useAccount);
          }
          await phone.synced();
          expectRows(await phone.rows(), theirs, 'the phone');
          expectRows(await accountRows(second), theirs, 'the new account');
          final backups = {
            ...await phone.backup(SnapshotReason.beforeSignIn),
            ...await phone.backup(SnapshotReason.beforeAccountSwitch),
          };
          expectRows(backups, made, 'the backup');
          expect(
            (await accountRows(first)).keys,
            containsAll(made.keys.toSet().difference({markKey('first', 6)})),
          );
        },
      );
    }, timeout: const Timeout(Duration(minutes: 10)));

    test('of bringing deleted cloud data back', () async {
      await closedAtEveryStep(
        prepare: (phone) async {
          final account = newAccount();
          await fill(phone.repo, 'guest');
          await signInAndSync(phone, account);
          final old = await phone.rows();
          await phone.auth.deleteCloudData();
          await mark(phone.repo, 'guest', 0, AttendanceStatus.skipped);
          await mark(phone.repo, 'guest', 7, AttendanceStatus.attended);
          await phone.repo.deleteCourse('guest-art');
          return (account, {...old, ...await phone.rows()});
        },
        act: (phone, prepared) => signInAndSync(
          phone,
          (prepared! as (String, Rows)).$1,
          bringBack: true,
        ),
        check: (phone, prepared) async {
          final (account, made) = prepared! as (String, Rows);
          if (!phone.signedIn) await phone.signIn(account, bringBack: true);
          await phone.synced();
          // Closed before it came back: Settings → Account still offers it.
          final summary = await phone.app.read(accountSummaryProvider.future);
          if (summary!.deletedAt != null) await phone.auth.restoreDeleted();
          await eventually(
            () async => (await phone.rows()).length == made.length,
            'everything is back',
          );
          await phone.synced();
          expectRows(await phone.rows(), made, 'the phone');
          expectRows(await accountRows(account), made, 'the account');
        },
      );
    }, timeout: const Timeout(Duration(minutes: 10)));
  });

  test('closed while it asks about replacing another account\'s data: '
      'nothing goes into the new account', () async {
    final phone = await Phone.create();
    await fill(phone.repo, 'first');
    final first = newAccount();
    await phone.signIn(first);
    await phone.synced();
    await phone.auth.signOut(SignOutMode.keepData);
    final (second, theirs) = await accountWithData();
    final made = await phone.rows();

    final question = Completer<void>();
    unawaited(
      phone.auth.signIn(
        devName: second,
        confirmReplace: () {
          question.complete();
          return Completer<bool>().future;
        },
        chooseJoin: (_, _) async => null,
        offerRestore: (_) async => false,
      ),
    );
    await question.future;
    await phone.reopen();
    await Future<void>.delayed(const Duration(seconds: 1));
    expectRows(await accountRows(second), theirs, 'the new account');
    expectRows(await phone.rows(), made, 'the phone');
    expect(phone.signedIn, isFalse);
  });

  group('deleted cloud data brought back', () {
    late Phone phone;
    late String account;
    late Rows old;

    /// Synced, then the cloud data deleted; used as a guest since.
    setUp(() async {
      phone = await Phone.create();
      account = newAccount();
      await fill(phone.repo, 'guest');
      await phone.signIn(account);
      await phone.synced();
      old = await phone.rows();
      await phone.auth.deleteCloudData();
      expect(phone.attached, isNull);
      phone.asked.clear();
    });

    test('keeps what was marked since', () async {
      await mark(phone.repo, 'guest', 0, AttendanceStatus.skipped);
      await mark(phone.repo, 'guest', 7, AttendanceStatus.attended);
      await phone.repo.deleteCourse('guest-art');
      final made = {...old, ...await phone.rows()};
      await phone.signIn(account, bringBack: true);
      expect(phone.asked, ['bring back']);
      await eventually(
        () async => (await phone.rows()).length == made.length,
        'the deleted course is back',
      );
      await phone.synced();
      expectRows(await phone.rows(), made, 'the phone');
      expectRows(await accountRows(account), made, 'the account');
    });

    test('on an empty device, when the internet goes on the way: '
        'Try again brings it', () async {
      await phone.auth.signOut(SignOutMode.removeData);
      expect(await phone.rows(), isEmpty);
      phone.goesAt = '/v1/account/restore';
      expect(
        await phone.signIn(account, bringBack: true),
        SignInResult.restoring,
      );
      await eventually(
        () async => phone.app.read(restoreProvider) == RestorePhase.failed,
        'Welcome says it failed',
      );
      phone.goOnline();
      await phone.auth.retryRestore();
      await phone.synced();
      expectRows(await phone.rows(), old, 'the phone');
      expectRows(await accountRows(account), old, 'the account');
      expect(phone.app.read(restoreProvider), RestorePhase.idle);
    });
  });

  test('what a guest deleted and restores after joining reaches the account '
      'whole', () async {
    final phone = await Phone.create();
    await fill(phone.repo, 'guest');
    final made = await phone.rows();
    await phone.repo.deleteCourse('guest-art');
    final account = newAccount();
    await phone.signIn(account);
    await phone.synced();
    final deleted = (await phone.repo.recentlyDeleted()).single;
    await phone.repo.restoreDeleted(deleted);
    await phone.synced();
    expectRows(await phone.rows(), made, 'the phone');
    expectRows(await accountRows(account), made, 'the account');
  });
}
