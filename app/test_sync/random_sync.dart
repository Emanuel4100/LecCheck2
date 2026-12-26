// The random sync test's parts: pretend devices, the line between a device
// and the server, a random plan made from a seed, and the run that carries
// it out and checks the result. See random_sync_test.dart.
// ignore_for_file: invalid_use_of_visible_for_testing_member (part of a test)
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' show OrderingTerm, Variable;
import 'package:drift/native.dart';
import 'package:http/http.dart' as http;
import 'package:leccheck/core/auth/session.dart';
import 'package:leccheck/core/db/app_database.dart';
import 'package:leccheck/core/db/schedule_repository.dart';
import 'package:leccheck/core/sync/sync_config.dart';
import 'package:leccheck/core/sync/sync_engine.dart';
import 'package:leccheck/core/sync/sync_recorder.dart';
import 'package:leccheck/domain/local_date.dart';
import 'package:leccheck/domain/occurrence.dart';
import 'package:leccheck/domain/schedule_types.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef Tables = Map<String, List<Map<String, Object?>>>;

/// Something the test found wrong.
class SyncProblem implements Exception {
  SyncProblem(this.message);
  final String message;
  @override
  String toString() => message;
}

// ------------------------------------------------------------------ line --

/// Where the connection is lost.
enum Cut {
  /// The device's next push never reaches the server.
  beforePush('the push never arrives'),

  /// The server saves the push, but its answer is lost: the device doesn't
  /// know, and sends the same changes again later.
  beforeAnswer("the server's answer is lost"),

  /// Like [beforeAnswer], and what the server sent everyone is lost too.
  beforeAnything('everything the server sends back is lost'),

  /// While catching up, before the first page.
  beforeCatchUp('nothing of the catch-up arrives'),

  /// While catching up, after its first page.
  afterFirstPage('only the first page of the catch-up arrives');

  const Cut(this.text);
  final String text;

  bool get whileCatchingUp => this == beforeCatchUp || this == afterFirstPage;
}

/// The connection between one device and the real local server: passes every
/// message on, until it's told to lose the connection at an exact message.
class Line {
  Line._(this._server);

  final HttpServer _server;
  WebSocket? _device;
  WebSocket? _upstream;

  bool online = false;
  Cut? _cut;
  bool _pushed = false;
  Completer<void>? _done;

  Uri get uri => Uri.parse('ws://127.0.0.1:${_server.port}/v1/sync');

  static Future<Line> open() async {
    final line = Line._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));
    line._server.listen(line._accept, onError: (_) {});
    return line;
  }

  /// Loses the connection at [cut]; the future completes when it happened.
  Future<void> arm(Cut cut) {
    _cut = cut;
    _pushed = false;
    return (_done = Completer<void>()).future;
  }

  Future<void> goOffline() async {
    online = false;
    _cut = null;
    final (device, upstream) = (_device, _upstream);
    _device = _upstream = null;
    unawaited(device?.close(1001).catchError((Object _) {}));
    unawaited(upstream?.close().catchError((Object _) {}));
    if (_done?.isCompleted == false) _done!.complete();
  }

  Future<void> close() async {
    await goOffline();
    await _server.close(force: true);
  }

  Future<void> _accept(HttpRequest request) async {
    if (!online) return _refuse(request);
    if (!WebSocketTransformer.isUpgradeRequest(request)) {
      return _passOn(request);
    }
    final WebSocket upstream;
    try {
      upstream = await WebSocket.connect(
        SyncConfig.socket('/v1/sync').toString(),
        headers: {
          'Authorization': request.headers.value('Authorization') ?? '',
        },
      );
    } on Object {
      return _refuse(request);
    }
    if (!online) {
      unawaited(upstream.close());
      return _refuse(request);
    }
    final device = await WebSocketTransformer.upgrade(request);
    if (!online) {
      unawaited(upstream.close());
      unawaited(device.close(1001));
      return;
    }
    _device = device;
    _upstream = upstream;
    device.listen(
      (data) => _toServer(device, upstream, data as String),
      onDone: () => unawaited(upstream.close().catchError((Object _) {})),
      onError: (_) {},
    );
    upstream.listen(
      (data) => _toDevice(device, data as String),
      onDone: () => unawaited(
        // Only "signed out" matters; a lost server has no code to pass on.
        device
            .close(upstream.closeCode == 4001 ? 4001 : 1001)
            .catchError((Object _) {}),
      ),
      onError: (_) {},
    );
  }

  /// After a few failed tries the app asks whether its sign-in is still good:
  /// an ordinary request, which can arrive just as the line is back.
  static Future<void> _passOn(HttpRequest request) async {
    try {
      final reply = await http.post(
        SyncConfig.api(request.uri.path),
        headers: {
          'Authorization': request.headers.value('Authorization') ?? '',
        },
      );
      request.response
        ..statusCode = reply.statusCode
        ..write(reply.body);
      await request.response.close();
    } on Object {
      return _refuse(request);
    }
  }

  static Future<void> _refuse(HttpRequest request) async {
    try {
      final socket = await request.response.detachSocket(writeHeaders: false);
      socket.destroy();
    } on Object {
      // The device gave up first.
    }
  }

  void _toServer(WebSocket device, WebSocket upstream, String data) {
    if (_device != device) return;
    if (data.startsWith('{"t":"push"')) {
      if (_cut == Cut.beforePush) {
        unawaited(goOffline());
        return;
      }
      _pushed = true;
    }
    upstream.add(data);
  }

  void _toDevice(WebSocket device, String data) {
    if (_device != device) return;
    switch (_cut) {
      case Cut.beforeAnswer || Cut.beforeAnything when _pushed:
        if (data.startsWith('{"t":"ack"')) {
          unawaited(goOffline());
          return;
        }
        if (_cut == Cut.beforeAnything) return;
      case Cut.beforeCatchUp || Cut.afterFirstPage
          when data.startsWith('{"t":"changes"') &&
              data.contains('"catchUp":true'):
        if (_cut == Cut.afterFirstPage) device.add(data);
        unawaited(goOffline());
        return;
      default:
    }
    device.add(data);
  }
}

// --------------------------------------------------------------- journal --

/// One change a device made: what the final check is based on. Kept apart
/// from the outbox, which forgets a change once it's sent.
class Written {
  Written({
    required this.device,
    required this.seq,
    required this.tbl,
    required this.id,
    required this.patch,
    required this.hlc,
    required this.ifAbsent,
    required this.knownAt,
    required this.event,
  });

  final String device;
  final int seq;
  final String tbl;
  final String id;
  Map<String, Object?> patch;
  String hlc;
  final bool ifAbsent;

  /// The last moment everything on the server was on this device.
  final int knownAt;

  /// The event it was made in.
  final int event;

  /// The moment it was seen to be on the server.
  int? savedAt;

  String get row => '$tbl/$id';

  /// Whether the device that made [later] had this change by then.
  bool wasKnownTo(Written later) => device == later.device
      ? seq < later.seq
      : savedAt != null && savedAt! <= later.knownAt;

  @override
  String toString() =>
      '$device, event $event, $hlc${ifAbsent ? ' (only if missing)' : ''}';
}

/// The app's recorder, which also writes every change down for the check.
class JournalRecorder extends SyncRecorder {
  JournalRecorder({
    required super.db,
    required super.prefs,
    required super.wallClock,
    required this.device,
  });

  final PretendDevice device;

  @override
  Future<void> record(
    String table,
    String rowId,
    Map<String, Object?> patch, {
    bool ifAbsent = false,
  }) async {
    await super.record(table, rowId, patch, ifAbsent: ifAbsent);
    final entry =
        await (db.select(db.outbox)
              ..orderBy([(o) => OrderingTerm.desc(o.seq)])
              ..limit(1))
            .getSingle();
    device.journal[entry.seq] = Written(
      device: device.name,
      seq: entry.seq,
      tbl: table,
      id: rowId,
      patch: Map.of(jsonDecode(entry.patch) as Map<String, Object?>),
      hlc: entry.hlc,
      ifAbsent: ifAbsent,
      knownAt: device.knownAt,
      event: device.run.event,
    );
  }

  /// A refused change goes out again with a new clock, without the fields a
  /// later change of this device also sets.
  @override
  Future<void> restamp(Iterable<int> seqs) async {
    await super.restamp(seqs);
    await _follow(seqs);
  }

  @override
  Future<void> dropReplaced({required Iterable<int> accepted}) async {
    final refused = await (db.select(
      db.outbox,
    )..where((o) => o.rejected.isNotNull())).get();
    await super.dropReplaced(accepted: accepted);
    await _follow([for (final o in refused) o.seq]);
  }

  /// Writes down what became of refused changes, and checks that only a
  /// later change of the same field may have replaced a part of one.
  Future<void> _follow(Iterable<int> seqs) async {
    for (final seq in seqs) {
      final written = device.journal[seq]!;
      final entry = await (db.select(
        db.outbox,
      )..where((o) => o.seq.equals(seq))).getSingleOrNull();
      final patch = entry == null
          ? <String, Object?>{}
          : jsonDecode(entry.patch) as Map<String, Object?>;
      for (final field in written.patch.keys) {
        if (patch.containsKey(field)) continue;
        final replaced = device.journal.values.any(
          (w) =>
              w.seq > seq &&
              !w.ifAbsent &&
              w.row == written.row &&
              w.patch.containsKey(field),
        );
        if (!replaced) {
          device.run.problems.add(
            '${written.row}.$field: a refused change was dropped ($written)',
          );
        }
      }
      written
        ..patch = Map.of(patch)
        ..hlc = entry?.hlc ?? written.hlc;
    }
  }
}

// ---------------------------------------------------------------- device --

class PretendDevice {
  PretendDevice._(this.run, this.name, this.prefs, this.line);

  final SyncRun run;
  final String name;
  final SharedPreferencesWithCache prefs;
  final Line line;
  final AppDatabase db = AppDatabase(NativeDatabase.memory());
  late final ScheduleRepository repo = ScheduleRepository(db);
  late JournalRecorder recorder;
  SyncEngine? engine;

  final Map<int, Written> journal = {};
  int knownAt = -1;

  /// How wrong this device's clock is.
  int clockErrorMs = 0;
  final List<DeletionReceipt> receipts = [];

  static Future<PretendDevice> create(SyncRun run, String name) async {
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(),
    );
    // Every device's settings live in the same pretend storage, but each
    // keeps its own copy in memory: only the start has to be cleared.
    await prefs.setString('sync.node', 'device-$name'.padRight(16, '0'));
    await prefs.remove('sync.hlc');
    await prefs.remove('sync.clockOffset');
    final device = PretendDevice._(run, name, prefs, await Line.open());
    device._newRecorder();
    return device;
  }

  void _newRecorder() => recorder = JournalRecorder(
    db: db,
    prefs: prefs,
    wallClock: () => DateTime.now().millisecondsSinceEpoch + clockErrorMs,
    device: this,
  );

  /// Starts the app: with what's in the database and settings, nothing else.
  void openApp() {
    _newRecorder();
    repo.recorder = recorder;
    engine = SyncEngine(
      db: db,
      repo: repo,
      recorder: recorder,
      session: run.session,
      watchLifecycle: false,
      socketUri: line.uri,
      onSessionRevoked: (reason) =>
          run.problems.add('$name was signed out: $reason'),
    )..start();
  }

  Future<void> closeApp() async {
    final engine = this.engine;
    this.engine = null;
    await engine?.dispose();
    await engine?.idle;
  }

  Future<int> waiting() async => (await db.select(db.outbox).get()).length;

  Future<int> cursor() async =>
      int.tryParse(
        (await (db.select(
                  db.syncMeta,
                )..where((m) => m.key.equals('lastVersion'))).getSingleOrNull())
                ?.value ??
            '',
      ) ??
      0;

  /// Every row, deleted ones too: `table/id` → fields.
  Future<Map<String, Map<String, Object?>>> rows() async => {
    for (final MapEntry(key: table, value: rows) in (await repo.exportRows(
      includeDeleted: true,
    )).entries)
      for (final row in rows) '$table/${row['id']}': row,
  };

  Future<bool> exists(String table, String id) async =>
      (await db
              .customSelect(
                'SELECT 1 FROM $table WHERE id = ? AND deleted = 0',
                variables: [Variable.withString(id)],
              )
              .get())
          .isNotEmpty;

  Future<void> dispose() async {
    await closeApp();
    await line.close();
    await db.close();
  }
}

// ------------------------------------------------------------------ plan --

/// One thing a person does on one device.
class Act {
  Act(this.device, this.text, this.go);
  final int device;
  final String text;

  /// Does it with what the device has now: nothing when what it's about
  /// isn't there (deleted elsewhere, or not synced yet).
  final Future<void> Function(PretendDevice d) go;
}

/// Things that happen at the same time (in order on each device). The next
/// event starts when every device that is online has finished syncing.
class Event {
  Event(this.text, {this.acts = const [], this.before, this.after});
  final String text;
  final List<Act> acts;

  /// Right before [acts], and right after they were done.
  final Future<void> Function(SyncRun run)? before;
  final Future<void> Function(SyncRun run)? after;
}

const _names = ['phone', 'laptop', 'tablet', 'work', 'old'];

class _DevicePlan {
  bool joined = false;
  bool open = false;
  bool online = false;
}

/// Everything that will happen, chosen from [seed] before anything runs: the
/// same seed is always the same events in the same order, however the
/// devices race each other.
class SyncPlan {
  SyncPlan(this.seed) : _random = Random(seed) {
    deviceCount = 3 + _random.nextInt(3);
    _devices = [for (var i = 0; i < deviceCount; i++) _DevicePlan()];
    // Two devices from the start; the others join on the way.
    for (var i = 0; i < 2; i++) {
      events.add(_join(i, guest: i == 1 && _chance(0.3)));
    }
    events.add(
      Event('', acts: [_newSemester(0), _newCourse(0), _newCourse(0)]),
    );
    final length = 15 + _random.nextInt(26);
    for (var i = 0; i < length; i++) {
      events.add(_next());
    }
  }

  final int seed;
  final Random _random;
  late final int deviceCount;
  late final List<_DevicePlan> _devices;
  final List<Event> events = [];

  int _last = 0;
  final _semesters = <String>[];
  final _courses = <String>[];
  final _meetings = <String>[];
  final _ranges = <(String, String)>[];
  int _backups = 0;
  bool _hadBigDay = false;

  bool _chance(double p) => _random.nextDouble() < p;
  T _pick<T>(List<T> from) => from[_random.nextInt(from.length)];
  String _id(String prefix) => '$prefix${++_last}';

  /// Mostly recent things, so that devices often change the same ones.
  T _recent<T>(List<T> from) => _chance(0.7)
      ? from[max(0, from.length - 1 - _random.nextInt(3))]
      : _pick(from);

  List<int> _where(bool Function(_DevicePlan d) test) => [
    for (final (i, d) in _devices.indexed)
      if (test(d)) i,
  ];

  // --- events

  Event _next() {
    final working = _where((d) => d.joined && d.open);
    final live = _where((d) => d.joined && d.open && d.online);
    final offline = _where((d) => d.joined && d.open && !d.online);
    final closed = _where((d) => d.joined && !d.open);
    final outside = _where((d) => !d.joined);
    final roll = _random.nextInt(100);

    if (roll < 4 && outside.isNotEmpty) {
      return _join(outside.first, guest: _chance(0.6));
    }
    if (roll < 14 && live.isNotEmpty) {
      final d = _pick(live);
      _devices[d].online = false;
      return Event(
        '${_names[d]} goes offline',
        before: (run) => run.offline(d),
      );
    }
    if (roll < 28 && offline.isNotEmpty) {
      final d = _pick(offline);
      _devices[d].online = true;
      // Others may be changing things while it catches up.
      final acts = _chance(0.5) ? _acts(live) : <Act>[];
      return Event(
        '${_names[d]} comes back online',
        before: (run) => run.online(d),
        acts: acts,
      );
    }
    if (roll < 40 && live.isNotEmpty) {
      final d = _pick(live);
      _devices[d].online = false;
      final cut = _pick(Cut.values.where((c) => !c.whileCatchingUp).toList());
      return Event(
        '${_names[d]} loses the connection while sending: ${cut.text}',
        before: (run) async => run.arm(d, cut),
        acts: [for (var i = _random.nextInt(3); i >= 0; i--) _act(d)],
        after: (run) => run.waitForCut(d),
      );
    }
    if (roll < 46 && offline.isNotEmpty) {
      final d = _pick(offline);
      final cut = _pick(Cut.values.where((c) => c.whileCatchingUp).toList());
      return Event(
        '${_names[d]} connects and loses the connection again: ${cut.text}',
        before: (run) async {
          run.arm(d, cut);
          await run.online(d);
        },
        after: (run) => run.waitForCut(d, always: true),
      );
    }
    if (roll < 51 && working.length > 1) {
      final d = _pick(working);
      _devices[d].open = false;
      return Event(
        '${_names[d]} closes LecCheck',
        before: (run) => run.devices[d].closeApp(),
      );
    }
    if (roll < 58 && closed.isNotEmpty) {
      final d = _pick(closed);
      _devices[d].open = true;
      return Event(
        '${_names[d]} opens LecCheck${_devices[d].online ? '' : ', offline'}',
        before: (run) async => run.devices[d].openApp(),
      );
    }
    if (roll < 63 && closed.isNotEmpty) {
      final d = _pick(closed);
      return Event(
        '${_names[d]}: a mark from a notification while LecCheck is closed',
        acts: [_mark(d)],
        after: _devices[d].online
            ? (run) => run.syncClosed(run.devices[d])
            : null,
      );
    }
    if (roll < 67) {
      final d = _pick(_where((d) => d.joined));
      final (error, text) = _pick(const [
        (0, 'right'),
        (0, 'right'),
        (-90 * 1000, '90 seconds slow'),
        (270 * 1000, '4.5 minutes fast'),
        (3 * 60 * 60 * 1000, '3 hours fast'),
        (-2 * 24 * 60 * 60 * 1000, '2 days slow'),
      ]);
      return Event(
        "${_names[d]}'s clock is now $text",
        before: (run) async => run.devices[d].clockErrorMs = error,
      );
    }
    if (roll < 70) {
      _backups++;
      final d = _pick(working);
      return Event(
        '${_names[d]} makes backup $_backups',
        before: (run) async => run.backups.add(
          await run.devices[d].repo.exportRows(includeDeleted: true),
        ),
      );
    }
    if (roll < 73 && _backups > 0) {
      final d = _pick(working);
      final backup = _random.nextInt(_backups);
      final kind = _random.nextInt(3);
      return Event(
        '',
        acts: [
          Act(
            d,
            '${['adds what is missing from', 'imports (replace)', 'restores'][kind]} '
            'backup ${backup + 1}',
            (d) async {
              final live = d.run.liveRows(backup);
              await switch (kind) {
                0 => d.repo.importRows(live),
                1 => d.repo.importRows(live, mode: ImportMode.replace),
                _ => d.repo.restoreAll(d.run.backups[backup]),
              };
            },
          ),
          if (_chance(0.5)) ..._acts(live),
        ],
      );
    }
    if (roll < 74 && !_hadBigDay) {
      // More rows than fit in one push or one page of a catch-up (500).
      _hadBigDay = true;
      final d = _pick(working);
      final meeting = _recent(_meetings);
      return Event(
        '',
        acts: [
          Act(d, 'marks 620 classes of $meeting at once', (d) async {
            if (!await d.exists('meetings', meeting)) return;
            await d.repo.setStatuses([
              for (var i = 0; i < 620; i++)
                _session(meeting, _start.addDays(i)),
            ], AttendanceStatus.attended);
          }),
        ],
      );
    }
    return Event('', acts: _acts(working));
  }

  /// One to five changes, on one or more of [devices] at the same time.
  List<Act> _acts(List<int> devices) => [
    if (devices.isNotEmpty)
      for (var i = _random.nextInt(5); i >= 0; i--) _act(_pick(devices)),
  ];

  Event _join(int i, {required bool guest}) {
    final own = <Act>[];
    if (guest) {
      own.addAll([_newSemester(i), _newCourse(i), if (_chance(0.5)) _mark(i)]);
    }
    // An old backup of the account on a new device, from before signing in.
    final backup = guest && _backups > 0 && _chance(0.5)
        ? _random.nextInt(_backups)
        : null;
    _devices[i]
      ..joined = true
      ..open = true
      ..online = true;
    return Event(
      '${_names[i]} signs in${guest ? ', with data of its own' : ''}'
      '${backup == null ? '' : ' and backup ${backup + 1}'}',
      before: (run) async {
        final d = run.devices[i];
        for (final act in own) {
          await act.go(d);
        }
        if (backup != null) {
          await d.repo.importRows(run.liveRows(backup));
        }
        if (guest) await d.recorder.enqueueAll(d.repo);
        d
          ..line.online = true
          ..openApp();
      },
    );
  }

  // --- acts

  static final _start = LocalDate.parse('2026-10-18');

  static Occurrence _session(String meeting, LocalDate date) => Occurrence(
    id: sessionId(meeting, date),
    meetingId: meeting,
    courseId: '',
    type: SessionType.lecture,
    originalDate: date,
    date: date,
    startMin: 600,
    endMin: 720,
    location: '',
    status: AttendanceStatus.pending,
    explicitStatus: null,
    noClassDay: false,
    isMoved: false,
    isOneOff: false,
    number: null,
    notes: '',
    recordingUrl: null,
  );

  Act _act(int d) => switch (_random.nextInt(100)) {
    < 30 => _mark(d),
    < 48 => _sessionEdit(d),
    < 52 when _semesters.length < 3 => _newSemester(d),
    < 60 when _courses.length < 12 => _newCourse(d),
    < 72 => _editCourse(d),
    < 77 => _deleteCourse(d),
    < 80 => _deleteMeeting(d),
    < 85 => _undo(d),
    < 88 => _restoreDeleted(d),
    < 93 => _moveMeeting(d),
    < 97 => _noClass(d),
    < 98 => _deleteSemester(d),
    _ => _setting(d),
  };

  Act _newSemester(int d) {
    final id = _id('s');
    _semesters.add(id);
    return Act(
      d,
      'new semester $id',
      (d) => d.repo.saveSemester(
        SemesterInfo(
          id: id,
          name: 'Semester $id',
          start: _start,
          end: LocalDate.parse('2027-01-22'),
        ),
      ),
    );
  }

  MeetingRule _meeting(String course, {int? weekday}) {
    final id = _id('m');
    _meetings.add(id);
    return MeetingRule(
      id: id,
      courseId: course,
      type: _pick(SessionType.attendable),
      kind: MeetingKind.weekly,
      weekday: weekday ?? 1 + _random.nextInt(7),
      startMin: 600,
      endMin: 720,
    );
  }

  /// [m] with its "Never recorded" switch pressed.
  static MeetingRule _flipRecorded(MeetingRule m) => MeetingRule(
    id: m.id,
    courseId: m.courseId,
    type: m.type,
    kind: m.kind,
    weekday: m.weekday,
    date: m.date,
    startMin: m.startMin,
    endMin: m.endMin,
    location: m.location,
    intervalWeeks: m.intervalWeeks,
    validFrom: m.validFrom,
    validUntil: m.validUntil,
    links: m.links,
    notRecorded: !m.notRecorded,
  );

  Act _newCourse(int d) {
    final id = _id('c');
    final semester = _recent(_semesters);
    _courses.add(id);
    final meetings = [
      for (var i = _random.nextInt(2); i >= 0; i--) _meeting(id),
    ];
    final requirements = [
      if (_chance(0.4))
        AttendanceRequirement(id: _id('r'), courseId: id, minPercent: 80),
    ];
    return Act(d, 'new course $id in $semester', (d) async {
      if (!await d.exists('semesters', semester)) return;
      await d.repo.saveCourse(
        CourseInfo(id: id, semesterId: semester, name: 'Course $id'),
        meetings: meetings,
        requirements: requirements,
      );
    });
  }

  /// The course editor: opened, changed and saved a moment later, while
  /// changes of other devices may arrive.
  Act _editCourse(int d) {
    final id = _recent(_courses);
    final text = 'v${++_last}';
    final field = _random.nextInt(5);
    final added = _chance(0.2) ? _meeting(id) : null;
    final removes = _chance(0.15);
    final openFor = Duration(milliseconds: _random.nextInt(8));
    return Act(
      d,
      'edits ${['the name', 'the notes', 'the links', 'the lecturer', 'never recorded'][field]} of $id ($text)'
      '${added == null ? '' : ', adds ${added.id}'}'
      '${removes ? ', removes a meeting' : ''}',
      (d) async {
        CourseInfo? c;
        final meetings = <MeetingRule>[];
        final requirements = <AttendanceRequirement>[];
        for (final s in await d.repo.semesters()) {
          final data = await d.repo.loadSemesterData(s.id);
          c ??= data?.courses.where((c) => c.id == id).firstOrNull;
          meetings.addAll(data?.meetings.where((m) => m.courseId == id) ?? []);
          requirements.addAll(
            data?.requirements.where((r) => r.courseId == id) ?? [],
          );
        }
        if (c == null) return;
        await Future<void>.delayed(openFor);
        await d.repo.saveCourse(
          CourseInfo(
            id: id,
            semesterId: c.semesterId,
            name: field == 0 ? 'Course $id $text' : c.name,
            notes: field == 1 ? 'notes $text' : c.notes,
            links: field == 2
                ? [NamedLink(title: text, url: 'https://example.com/$text')]
                : c.links,
            lecturer: field == 3 ? 'Dr. $text' : c.lecturer,
            colorKey: c.colorKey,
            sortOrder: c.sortOrder,
          ),
          base: CourseBase(
            course: c,
            meetings: meetings,
            requirements: requirements,
          ),
          meetings: [
            for (final m in meetings.skip(removes ? 1 : 0))
              field == 4 ? _flipRecorded(m) : m,
            ?added,
          ],
          requirements: requirements,
        );
      },
    );
  }

  Act _deleteCourse(int d) {
    final id = _recent(_courses);
    return Act(d, 'deletes $id', (d) async {
      if (!await d.exists('courses', id)) return;
      d.receipts.add(await d.repo.deleteCourse(id));
    });
  }

  Act _deleteMeeting(int d) {
    final id = _recent(_meetings);
    return Act(d, 'deletes $id', (d) async {
      if (!await d.exists('meetings', id)) return;
      d.receipts.add(await d.repo.deleteMeeting(id));
    });
  }

  Act _deleteSemester(int d) {
    final id = _pick(_semesters);
    return Act(d, 'deletes $id', (d) async {
      if (!await d.exists('semesters', id)) return;
      d.receipts.add(await d.repo.deleteSemester(id));
    });
  }

  Act _undo(int d) => Act(d, 'undoes its last delete', (d) async {
    if (d.receipts.isEmpty) return;
    await d.repo.undoDeletion(d.receipts.removeLast());
  });

  Act _restoreDeleted(int d) {
    final n = _random.nextInt(100);
    return Act(d, 'restores something from Recently deleted', (d) async {
      final items = await d.repo.recentlyDeleted();
      if (items.isEmpty) return;
      items.sort((a, b) => a.id.compareTo(b.id));
      await d.repo.restoreDeleted(items[n % items.length]);
    });
  }

  Act _moveMeeting(int d) {
    final id = _recent(_meetings);
    final weekday = 1 + _random.nextInt(7);
    final start = 480 + 30 * _random.nextInt(16);
    return Act(d, 'moves $id to day $weekday, minute $start', (d) async {
      for (final s in await d.repo.semesters()) {
        final data = await d.repo.loadSemesterData(s.id);
        final m = data?.meetings.where((m) => m.id == id).firstOrNull;
        if (m == null) continue;
        await d.repo.moveMeeting(
          m,
          m.movedTo(weekday: weekday, startMin: start, endMin: start + 90),
          weekStart: s.weekStart,
        );
      }
    });
  }

  /// A class of a meeting: few weeks, so devices often pick the same one.
  (String, LocalDate) _class() =>
      (_recent(_meetings), _start.addDays(_random.nextInt(4) * 7));

  Act _mark(int d) {
    final (meeting, date) = _class();
    final status = _chance(0.1) ? null : _pick(AttendanceStatus.values);
    return Act(
      d,
      'marks $meeting ${date.toIso()} ${status?.key ?? '(cleared)'}',
      (d) async {
        if (!await d.exists('meetings', meeting)) return;
        await d.repo.setStatusFor(
          meetingId: meeting,
          originalDate: date,
          status: status,
        );
      },
    );
  }

  Act _sessionEdit(int d) {
    final (meeting, date) = _class();
    final session = _session(meeting, date);
    final text = 'v${++_last}';
    final url = 'https://example.com/$text';
    final to = date.addDays(1 + _random.nextInt(5));
    final (what, Future<void> Function(ScheduleRepository r) go) = _pick([
      ('notes $text', (r) => r.setSessionNotes(session, text)),
      ('subject $text', (r) => r.setSessionSubject(session, text)),
      ('link $text', (r) => r.setRecordingUrl(session, url)),
      ('no link', (r) => r.setRecordingUrl(session, '')),
      ('found link $text', (r) => r.useFoundRecording(session, url)),
      ('left out', (r) => r.setExcluded(session, excluded: true)),
      ('counted', (r) => r.setExcluded(session, excluded: false)),
      (
        'moved to ${to.toIso()}',
        (r) => r.moveSession(
          session,
          date: to,
          startMin: 660,
          endMin: 780,
          location: text,
        ),
      ),
      ('moved back', (r) => r.resetSessionMove(session)),
    ]);
    return Act(d, '$meeting ${date.toIso()}: $what', (d) async {
      if (await d.exists('meetings', meeting)) await go(d.repo);
    });
  }

  Act _noClass(int d) {
    if (_chance(0.4)) {
      final semester = _recent(_semesters);
      final date = _start.addDays(_random.nextInt(3));
      final adds = _chance(0.6);
      return Act(
        d,
        '${adds ? 'applies' : 'removes'} the holiday ${date.toIso()} in $semester',
        (d) async {
          if (!await d.exists('semesters', semester)) return;
          await d.repo.applyHolidays(
            semester,
            add: {if (adds) date: 'Holiday'},
            remove: [if (!adds) date],
          );
        },
      );
    }
    if (_ranges.isNotEmpty && _chance(0.5)) {
      final (id, semester) = _pick(_ranges);
      if (_chance(0.5)) {
        return Act(d, 'deletes the days off $id', (d) async {
          if (!await d.exists('no_class_ranges', id)) return;
          d.receipts.add(await d.repo.deleteNoClassRange(id));
        });
      }
      return _saveRange(d, id, semester);
    }
    final range = (_id('n'), _recent(_semesters));
    _ranges.add(range);
    return _saveRange(d, range.$1, range.$2);
  }

  Act _saveRange(int d, String id, String semester) {
    final text = 'v${++_last}';
    final start = _start.addDays(_random.nextInt(60));
    return Act(d, 'saves the days off $id ($text)', (d) async {
      if (!await d.exists('semesters', semester)) return;
      await d.repo.saveNoClassRange(
        NoClassRange(
          id: id,
          semesterId: semester,
          start: start,
          end: start.addDays(2),
          label: text,
        ),
      );
    });
  }

  Act _setting(int d) {
    final on = _chance(0.5);
    return _chance(0.5)
        ? Act(d, 'sets 24-hour time to $on', (d) => d.repo.setUse24h(on))
        : Act(
            d,
            'sets class numbers to $on',
            (d) => d.repo.setMeetingNumbers(on),
          );
  }
}

// ------------------------------------------------------------------- run --

/// Carries out a plan against the real server and checks the result.
class SyncRun {
  SyncRun(this.plan, this.session);

  final SyncPlan plan;
  final Session session;
  final List<PretendDevice> devices = [];
  final List<Tables> backups = [];
  final List<String> log = [];

  /// A backup without its deleted rows, as a backup file has it.
  Tables liveRows(int backup) => {
    for (final MapEntry(:key, :value) in backups[backup].entries)
      key: [
        for (final row in value)
          if (row['deleted'] != true) row,
      ],
  };

  /// Found while running, outside the main flow.
  final List<String> problems = [];

  /// The event going on.
  int event = 0;
  final Map<int, Future<void>> _cuts = {};
  int cutsDone = 0;

  Iterable<Written> get journal => devices.expand((d) => d.journal.values);

  Future<void> go() async {
    for (var i = 0; i < plan.deviceCount; i++) {
      devices.add(await PretendDevice.create(this, _names[i]));
    }
    for (final (i, e) in plan.events.indexed) {
      event = i + 1;
      log.add(
        [
          '$event.',
          if (e.text.isNotEmpty) e.text,
          for (final a in e.acts) '${_names[a.device]}: ${a.text}',
        ].join(e.acts.length + (e.text.isEmpty ? 0 : 1) > 1 ? '\n     ' : ' '),
      );
      await e.before?.call(this);
      // Devices at the same time; each does its own things in order.
      final byDevice = <int, List<Act>>{};
      for (final a in e.acts) {
        (byDevice[a.device] ??= []).add(a);
      }
      await Future.wait([
        for (final MapEntry(key: d, value: acts) in byDevice.entries)
          () async {
            for (final a in acts) {
              await a.go(devices[d]);
            }
          }(),
      ]);
      await e.after?.call(this);
      await settle();
    }
    event++;
    log.add('$event. everyone opens LecCheck and is online');
    for (final d in devices) {
      if (d.engine == null) d.openApp();
      d.line.online = true;
    }
    await settle();
    await _checkWinners();
  }

  Future<void> dispose() async {
    for (final d in devices) {
      await d.dispose();
    }
  }

  // --- the connection

  Future<void> offline(int i) async {
    final d = devices[i];
    await d.line.goOffline();
    await _noticed(d);
  }

  Future<void> online(int i) async {
    devices[i].line.online = true;
    unawaited(devices[i].engine!.syncNow());
  }

  void arm(int i, Cut cut) {
    _cuts[i] = devices[i].line.arm(cut);
  }

  /// Waits for the armed cut. Without anything to send (the changes found
  /// nothing to change) the connection is lost all the same.
  Future<void> waitForCut(int i, {bool always = false}) async {
    final d = devices[i];
    if (always || await d.waiting() > 0) {
      await _within(_cuts.remove(i)!, '${d.name} losing the connection');
      cutsDone++;
    } else {
      await d.line.goOffline();
    }
    await _noticed(d);
  }

  /// Until the device knows it's offline and handled what it had received.
  Future<void> _noticed(PretendDevice d) async {
    await _until(
      () async => d.engine!.state.phase == SyncPhase.offline,
      () async => '${d.name} noticing that it is offline',
    );
    await d.engine!.idle;
  }

  /// The background sync of notifications and the widget.
  Future<void> syncClosed(PretendDevice d) => SyncEngine.syncOverHttp(
    db: d.db,
    repo: d.repo,
    recorder: d.repo.recorder! as SyncRecorder,
    session: session,
  );

  /// Waits until every open, online device sent everything and received
  /// everything, then compares them.
  Future<void> settle() async {
    final live = [
      for (final d in devices)
        if (d.engine != null && d.line.online) d,
    ];
    if (live.isNotEmpty) {
      await _until(
        () async {
          final cursors = [for (final d in devices) await d.cursor()];
          final newest = cursors.reduce(max);
          for (final (i, d) in devices.indexed) {
            if (!live.contains(d)) continue;
            final state = d.engine!.state;
            if (state.phase == SyncPhase.offline) {
              unawaited(d.engine!.syncNow());
              return false;
            }
            if (state.phase != SyncPhase.synced ||
                state.pending > 0 ||
                state.failed > 0 ||
                cursors[i] != newest ||
                await d.waiting() > 0) {
              return false;
            }
          }
          return true;
        },
        () async =>
            'every online device to finish syncing:\n${[for (final d in devices) '  ${d.name}: ${live.contains(d) ? d.engine!.state.phase.name : 'away'}, '
                  '${d.engine?.state.pending} to send, ${d.engine?.state.failed} refused, '
                  '${await d.waiting()} in the outbox, at version ${await d.cursor()}'].join('\n')}',
      );
    }
    for (final d in devices) {
      final outbox = await d.db.select(d.db.outbox).get();
      final waiting = {for (final o in outbox) o.seq};
      await _checkOwn(d, outbox);
      for (final w in d.journal.values) {
        if (w.savedAt == null && !waiting.contains(w.seq)) w.savedAt = event;
      }
    }
    for (final d in live) {
      d.knownAt = event;
    }
    if (live.length > 1) {
      final first = await live.first.rows();
      for (final other in live.skip(1)) {
        _same(live.first.name, first, other.name, await other.rows());
      }
    }
    _throwProblems();
    // The next event happens at a later time, also for the clocks.
    final now = DateTime.now().millisecondsSinceEpoch;
    while (DateTime.now().millisecondsSinceEpoch <= now) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
  }

  static const _limit = Duration(seconds: 30);

  Future<void> _within(Future<void> future, String what) => future.timeout(
    _limit,
    onTimeout: () => throw SyncProblem('Waited too long for $what'),
  );

  Future<void> _until(
    Future<bool> Function() check,
    Future<String> Function() what,
  ) async {
    final deadline = DateTime.now().add(_limit);
    while (!await check()) {
      if (DateTime.now().isAfter(deadline)) {
        throw SyncProblem('Waited too long for ${await what()}');
      }
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  // --- checks

  void _throwProblems() {
    if (problems.isEmpty) return;
    const shown = 12;
    throw SyncProblem(
      [
        ...problems.take(shown),
        if (problems.length > shown) '… and ${problems.length - shown} more',
      ].join('\n'),
    );
  }

  void _same(
    String nameA,
    Map<String, Map<String, Object?>> a,
    String nameB,
    Map<String, Map<String, Object?>> b,
  ) {
    for (final key in {...a.keys, ...b.keys}) {
      final (x, y) = (a[key], b[key]);
      if (x == null || y == null) {
        problems.add('$key: only on ${x == null ? nameB : nameA}');
        continue;
      }
      for (final field in {...x.keys, ...y.keys}) {
        if (jsonEncode(x[field]) != jsonEncode(y[field])) {
          problems.add(
            '$key.$field: ${jsonEncode(x[field])} on $nameA, '
            '${jsonEncode(y[field])} on $nameB',
          );
        }
      }
    }
  }

  /// What someone changed stays on their screen while it waits to be sent.
  Future<void> _checkOwn(PretendDevice d, List<OutboxEntry> outbox) async {
    if (outbox.isEmpty) return;
    final newest = <(String, String), Object?>{};
    for (final o in outbox..sort((a, b) => a.seq.compareTo(b.seq))) {
      if (o.ifAbsent) continue;
      (jsonDecode(o.patch) as Map<String, Object?>).forEach(
        (field, value) => newest[('${o.tbl}/${o.rowId}', field)] = value,
      );
    }
    final rows = await d.rows();
    for (final MapEntry(key: (row, field), :value) in newest.entries) {
      final shown = jsonEncode(rows[row]?[field]);
      if (shown != jsonEncode(value)) {
        problems.add(
          '$row.$field: ${d.name} shows $shown, but its own change to '
          '${jsonEncode(value)} still waits to be sent',
        );
      }
    }
  }

  /// Every row the server has.
  Future<Map<String, Map<String, Object?>>> _serverRows() async {
    final rows = <String, Map<String, Object?>>{};
    var since = 0;
    while (true) {
      final response = await http.post(
        SyncConfig.api('/v1/sync'),
        headers: {'Authorization': 'Bearer ${session.token}'},
        body: jsonEncode({'since': since, 'changes': const <Object>[]}),
      );
      if (response.statusCode != 200) {
        throw SyncProblem('The server answered ${response.statusCode}');
      }
      final body = jsonDecode(response.body) as Map<String, Object?>;
      for (final row in (body['rows']! as List).cast<Map<String, Object?>>()) {
        rows['${row['tbl']}/${row['id']}'] =
            row['data']! as Map<String, Object?>;
      }
      since = body['upto']! as int;
      if (body['more'] != true) return rows;
    }
  }

  /// The devices agree with each other by now ([settle]). Here: with the
  /// server too, and with what was done on them.
  Future<void> _checkWinners() async {
    final server = await _serverRows();
    _same('the server', server, devices.first.name, await devices.first.rows());

    final byField = <(String, String), List<Written>>{};
    for (final w in journal) {
      for (final field in w.patch.keys) {
        if (field != 'id') (byField[(w.row, field)] ??= []).add(w);
      }
    }
    for (final MapEntry(key: (row, field), value: all) in byField.entries) {
      // 1. The newest change won. A change that only fills what's missing
      // wins only over nothing, or over changes older than itself.
      final edits = [
        for (final w in all)
          if (!w.ifAbsent) w,
      ]..sort((a, b) => b.hlc.compareTo(a.hlc));
      final newest = edits.firstOrNull;
      final allowed = [
        ?newest,
        for (final w in all)
          if (w.ifAbsent && (newest == null || w.hlc.compareTo(newest.hlc) > 0))
            w,
      ];
      final value = jsonEncode(server[row]?[field]);
      if (!allowed.any((w) => jsonEncode(w.patch[field]) == value)) {
        problems.add(
          '$row.$field is $value, but the newest change made it '
          '${jsonEncode(allowed.first.patch[field])} (${allowed.first})',
        );
      }
      // 2. A change made by someone who already had an earlier one counts
      // as newer, whatever the clocks say.
      for (final later in edits) {
        for (final earlier in all) {
          if (!identical(earlier, later) &&
              earlier.wasKnownTo(later) &&
              earlier.hlc.compareTo(later.hlc) >= 0) {
            problems.add(
              '$row.$field: ${jsonEncode(later.patch[field])} ($later) was '
              'made over ${jsonEncode(earlier.patch[field])} ($earlier), but '
              'counts as older',
            );
          }
        }
      }
    }
    // Nothing on the server that nobody wrote.
    for (final MapEntry(key: row, value: data) in server.entries) {
      for (final field in data.keys) {
        if (field != 'id' && !byField.containsKey((row, field))) {
          problems.add('$row.$field: nobody wrote it');
        }
      }
    }
    _throwProblems();
  }
}
