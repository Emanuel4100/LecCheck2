import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:http/http.dart' as http;

import '../auth/session.dart';
import '../db/app_database.dart';
import '../db/schedule_repository.dart';
import '../dev/dev_log.dart';
import 'sync_config.dart';
import 'sync_recorder.dart';

enum SyncPhase { connecting, syncing, synced, offline }

@immutable
class SyncState {
  const SyncState(
    this.phase, {
    this.lastSyncedAt,
    this.pending = 0,
    this.failed = 0,
    this.heldUntil,
    this.upgradeRequired = false,
  });

  final SyncPhase phase;
  final DateTime? lastSyncedAt;

  /// Set while the server asked this device to wait (e.g. its daily limit
  /// is used up). Changes stay on the device and sync after this time.
  final DateTime? heldUntil;

  /// Local changes not yet confirmed by the server.
  final int pending;

  /// Local changes the server refused; kept on this device until retried.
  final int failed;

  /// The server only syncs with newer apps (`MIN_APP_BUILD`): changes stay
  /// on this device until LecCheck is updated.
  final bool upgradeRequired;

  @override
  bool operator ==(Object other) =>
      other is SyncState &&
      other.phase == phase &&
      other.lastSyncedAt == lastSyncedAt &&
      other.pending == pending &&
      other.failed == failed &&
      other.heldUntil == heldUntil &&
      other.upgradeRequired == upgradeRequired;

  @override
  int get hashCode => Object.hash(
    phase,
    lastSyncedAt,
    pending,
    failed,
    heldUntil,
    upgradeRequired,
  );
}

/// Keeps this device's database in sync with the user's Durable Object.
///
/// Local writes never wait for it: they land in SQLite and the outbox, and
/// the engine pushes them in the background. Server rows are applied as the
/// new base state with any still-pending local patches re-applied on top.
class SyncEngine {
  SyncEngine({
    required this.db,
    required this.repo,
    required this.recorder,
    required this._session,
    this.onSessionRevoked,
    this.renew,
    this.onPanopto,
    this.watchLifecycle = true,
    bool? pauseWhenHidden,
    this._socketUri,
  }) : pauseWhenHidden =
           pauseWhenHidden ?? (Platform.isAndroid || Platform.isIOS);

  final AppDatabase db;
  final ScheduleRepository repo;
  final SyncRecorder recorder;

  /// The server refused this session; called with how that showed.
  final void Function(String reason)? onSessionRevoked;
  final bool watchLifecycle;

  /// Renews an old session token before connecting (see
  /// `AuthService.renewIfNeeded`), so an app left open for weeks stays
  /// signed in. Returns null when the server revoked the session.
  final Future<Session?> Function(Session session)? renew;

  /// The account's Panopto vault or a pairing request changed.
  final void Function()? onPanopto;

  /// Phones drop the connection 30 s after the app goes to the background to
  /// save battery. Desktops keep it: a hidden window (another workspace, or
  /// minimized) should still receive changes live.
  final bool pauseWhenHidden;
  Session _session;

  /// Where to connect, if not the configured server (tests).
  final Uri? _socketUri;

  static const _cursorKey = 'lastVersion';
  static const _datasetKey = 'dataset';

  /// Set when the server's data was reset or restored (to the new dataset
  /// id), or a guest's data joins an account, until this device's rows are
  /// offered to it: kept in the database, so an app closed before that still
  /// offers them.
  static const _reofferKey = 'reoffer';

  /// The database schema (`AppDatabase.currentVersion`) of the last catch-up
  /// that downloaded every row. A version that doesn't know a table or a
  /// field drops it from the rows it receives, while its cursor moves past
  /// them; after an update to a newer schema the next catch-up starts from
  /// 0 again, so they come back. Saved only once that catch-up is complete.
  static const _downloadedAtKey = 'downloadedAtSchema';

  /// This connection's catch-up downloads every row ([_downloadedAtKey]).
  bool _fullDownload = false;

  final _states = StreamController<SyncState>.broadcast();
  SyncState _state = const SyncState(SyncPhase.connecting);
  DateTime? _lastSyncedAt;
  int _pending = 0;
  int _failed = 0;

  WebSocket? _socket;
  StreamSubscription<dynamic>? _socketSub;
  DateTime _lastHeard = DateTime.now();

  /// Called with the next message from the server ([syncNow] waits for one).
  final _onHeard = <VoidCallback>[];
  Timer? _pingTimer;
  Timer? _reconnectTimer;
  Timer? _pushTimer;
  Timer? _ackTimer;
  Timer? _pauseTimer;
  Timer? _holdTimer;
  StreamSubscription<(int, int)>? _outboxSub;
  AppLifecycleListener? _lifecycle;
  Future<void> _queue = Future.value();
  final _random = Random();

  int _attempt = 0;
  bool _connecting = false;
  bool _caughtUp = false;
  bool _paused = false;
  bool _disposed = false;
  String? _inflight;
  List<int> _inflightSeqs = const [];

  /// See [SyncState.heldUntil]; [_holds] counts holds in a row.
  DateTime? _heldUntil;
  bool _upgradeRequired = false;
  int _holds = 0;

  bool get _held => _heldUntil != null && DateTime.now().isBefore(_heldUntil!);

  SyncState get state => _state;

  /// Completes once the messages and pushes queued so far are handled.
  @visibleForTesting
  Future<void> get idle => _queue;

  /// Current state first, then every change.
  Stream<SyncState> get states => Stream.multi((controller) {
    controller.add(_state);
    final sub = _states.stream.listen(controller.add);
    controller.onCancel = sub.cancel;
  });

  set session(Session value) => _session = value;

  void start() {
    _outboxSub = db
        .customSelect(
          'SELECT COUNT(*) - COUNT(rejected) AS n, COUNT(rejected) AS failed '
          'FROM outbox',
          readsFrom: {db.outbox},
        )
        .watch()
        .map(
          (rows) => (rows.first.read<int>('n'), rows.first.read<int>('failed')),
        )
        .listen((counts) {
          _pending = counts.$1;
          _failed = counts.$2;
          _emit(_state.phase);
          if (_pending > 0) _schedulePush();
        });
    if (watchLifecycle) {
      _lifecycle = AppLifecycleListener(
        onPause: _onPause,
        onHide: _onPause,
        onResume: _onResume,
        onShow: _onResume,
      );
    }
    _connect();
  }

  Future<void> dispose() async {
    _disposed = true;
    _lifecycle?.dispose();
    for (final timer in [
      _pingTimer,
      _reconnectTimer,
      _pushTimer,
      _ackTimer,
      _pauseTimer,
      _holdTimer,
    ]) {
      timer?.cancel();
    }
    await _outboxSub?.cancel();
    await _socket?.close();
    await _states.close();
  }

  /// Queues the changes the server refused again ("Retry").
  Future<void> retryRejected() async {
    await recorder.retryRejected();
    unawaited(syncNow());
  }

  /// Push and pull right away ("Sync now"), even while held. True once the
  /// server has answered since and nothing waits to be sent; false when
  /// this device is offline or held again, or after [timeout]. While
  /// already synced nothing changed before, so "Sync now" showed nothing:
  /// now a ping checks that the connection still works (after a sleep it
  /// can be dead without any error).
  Future<bool> syncNow({Duration timeout = const Duration(seconds: 10)}) async {
    _holdTimer?.cancel();
    _heldUntil = null;
    final result = Completer<bool>();
    var heard = false;
    void check() {
      if (result.isCompleted) return;
      if (_state.phase == SyncPhase.offline || _held || _disposed) {
        result.complete(false);
      } else if (heard &&
          _state.phase == SyncPhase.synced &&
          _state.pending == 0) {
        result.complete(true);
      }
    }

    void onHeard() {
      heard = true;
      check();
    }

    _onHeard.add(onHeard);
    final states = _states.stream.listen((_) => check());
    try {
      final socket = _socket;
      if (socket == null) {
        _reconnectTimer?.cancel();
        _attempt = 0;
        unawaited(_connect());
      } else {
        socket.add('{"t":"ping"}');
        _schedulePush(immediate: true);
      }
      check();
      final ok = await result.future.timeout(timeout, onTimeout: () => false);
      // What the server sent until then is saved too.
      if (ok) await _queue;
      if (ok) _markSyncedIfIdle();
      return ok;
    } finally {
      _onHeard.remove(onHeard);
      await states.cancel();
    }
  }

  /// Settings → Developer: acts as if the server asked this device to wait
  /// [duration] (Account then shows "Sync paused until …").
  void simulateBusyServer(Duration duration) => _hold(
    retryAt:
        DateTime.now().millisecondsSinceEpoch +
        recorder.clock.offsetMs +
        duration.inMilliseconds,
  );

  // --------------------------------------------------------- connection --

  Future<void> _connect() async {
    // One connection at a time: "Sync now" and a return to the app can both
    // ask while a connection is still opening.
    if (_disposed || _paused || _socket != null || _connecting || _held) {
      return;
    }
    _connecting = true;
    _emit(SyncPhase.connecting);
    try {
      final renew = this.renew;
      if (renew != null) {
        final renewed = await renew(_session)
            .timeout(const Duration(seconds: 10), onTimeout: () => _session);
        if (renewed == null) {
          onSessionRevoked?.call('renewal refused');
          return;
        }
        _session = renewed;
      }
      if (_disposed || _paused) return;
      final socket = await WebSocket.connect(
        (_socketUri ?? SyncConfig.socket('/v1/sync')).toString(),
        headers: {'Authorization': 'Bearer ${_session.token}'},
      ).timeout(const Duration(seconds: 15));
      if (_disposed || _paused) {
        await socket.close();
        return;
      }
      _socket = socket;
      _attempt = 0;
      _caughtUp = false;
      _inflight = null;
      _lastHeard = DateTime.now();
      _socketSub = socket.listen(
        (data) {
          _lastHeard = DateTime.now();
          for (final heard in [..._onHeard]) {
            heard();
          }
          _enqueue(() => _onMessage(data));
        },
        onDone: () => _onClosed(socket, socket.closeCode),
        onError: (_) => _onClosed(socket, null),
        cancelOnError: true,
      );
      final build = await SyncConfig.appBuild;
      socket.add(
        jsonEncode({
          't': 'hello',
          'since': await _catchUpFrom(),
          'dataset': await _meta(db, _datasetKey),
          'app': ?build,
          'platform': ?SyncConfig.platform,
        }),
      );
      _pingTimer = Timer.periodic(_pingEvery, (_) => _ping(socket));
    } on Object catch (e) {
      final status = e is WebSocketException ? e.httpStatusCode : null;
      if (status == 503 || status == 429) {
        // The server (or Cloudflare, for its free plan's request limit) is
        // over capacity: don't spend more requests retrying every minute.
        _hold();
        return;
      }
      _emit(SyncPhase.offline);
      _scheduleReconnect();
      // Refused outright: ask now whether the session is still good, rather
      // than after a few retries (and a dead token's minute of "offline").
      if (status == 401 || _attempt == 3) unawaited(_checkSession());
    } finally {
      _connecting = false;
    }
  }

  /// Runs [task] after the messages and pushes before it. A failure (a
  /// database error, a malformed message) is logged and drops the
  /// connection, so catch-up runs again from the saved cursor; it never
  /// stops the tasks after it.
  void _enqueue(Future<void> Function() task) {
    _queue = _queue.then((_) => task()).catchError((Object e, StackTrace st) {
      debugPrint('Sync step failed: $e\n$st');
      DevLog.add('Sync step failed: $e');
      final socket = _socket;
      if (socket == null || _disposed) return;
      unawaited(_socketSub?.cancel());
      unawaited(socket.close().catchError((Object _) {}));
      _onClosed(socket, null);
    });
  }

  static const _pingEvery = Duration(seconds: 30);

  /// Pings keep the connection alive; the server answers each with a pong.
  /// After a laptop wakes from sleep the socket can be dead without any error,
  /// so silence for more than two pings means: drop it and reconnect.
  void _ping(WebSocket socket) {
    if (_socket != socket) return;
    if (DateTime.now().difference(_lastHeard) > _pingEvery * 2.5) {
      unawaited(_socketSub?.cancel());
      unawaited(socket.close().catchError((Object _) {}));
      _onClosed(socket, null);
      return;
    }
    socket.add('{"t":"ping"}');
  }

  void _onClosed(WebSocket socket, int? code) {
    // Events from a connection that was already replaced change nothing.
    if (_socket != socket) return;
    _socketSub = null;
    _pingTimer?.cancel();
    _ackTimer?.cancel();
    _socket = null;
    _inflight = null;
    _caughtUp = false;
    if (_disposed) return;
    if (code == 4001) {
      onSessionRevoked?.call('connection closed with 4001');
      return;
    }
    _emit(SyncPhase.offline);
    if (!_paused) _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (_disposed || _paused || _held) return;
    _reconnectTimer?.cancel();
    _attempt++;
    final seconds = min(60, pow(2, _attempt - 1).toInt());
    final jitter = _random.nextInt(1000);
    _reconnectTimer = Timer(
      Duration(milliseconds: seconds * 1000 + jitter),
      _connect,
    );
  }

  /// [path] on the sync server: the configured one, or the test server.
  Uri _api(String path) {
    final socket = _socketUri;
    if (socket == null) return SyncConfig.api(path);
    return socket.replace(
      scheme: socket.scheme == 'wss' ? 'https' : 'http',
      path: path,
    );
  }

  /// After repeated failures, or when the server refused the connection,
  /// distinguishes "offline" from "revoked".
  Future<void> _checkSession() async {
    try {
      final response = await http
          .post(
            _api('/v1/auth/renew'),
            headers: {'Authorization': 'Bearer ${_session.token}'},
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 401) {
        onSessionRevoked?.call('session check answered 401');
      }
    } on Object {
      // Still offline.
    }
  }

  /// The server can't save right now: every change stays in the outbox, and
  /// sync resumes at [retryAt] (server time, ms; 00:00 UTC when the free
  /// plan's daily limit is used up), or later if it keeps happening.
  void _hold({int? retryAt}) {
    _holds++;
    final backoff = Duration(seconds: min(3600, 30 << min(_holds, 7)));
    final now = DateTime.now().millisecondsSinceEpoch;
    final asked = Duration(
      milliseconds: max(0, (retryAt ?? 0) - now - recorder.clock.offsetMs),
    );
    var wait = asked > backoff ? asked : backoff;
    // Spread devices out, so they don't all come back at once.
    wait += Duration(
      milliseconds: _random.nextInt(min(300000, wait.inMilliseconds ~/ 10) + 1),
    );
    _heldUntil = DateTime.now().add(wait);
    _holdTimer?.cancel();
    _holdTimer = Timer(wait, () {
      _heldUntil = null;
      _attempt = 0;
      _emit(_state.phase);
      _connect();
    });
    final socket = _socket;
    if (socket != null) {
      unawaited(_socketSub?.cancel());
      unawaited(socket.close().catchError((Object _) {}));
      _onClosed(socket, null);
    } else {
      _emit(SyncPhase.offline);
    }
  }

  void _onPause() {
    if (!pauseWhenHidden) return;
    _pauseTimer?.cancel();
    _pauseTimer = Timer(const Duration(seconds: 30), () {
      _paused = true;
      _reconnectTimer?.cancel();
      _socket?.close();
    });
  }

  void _onResume() {
    _pauseTimer?.cancel();
    // Back in front while offline: retry now instead of waiting out the
    // backoff (up to a minute).
    if (!_paused && (_socket != null || _disposed)) return;
    _paused = false;
    _reconnectTimer?.cancel();
    _attempt = 0;
    _connect();
  }

  // ----------------------------------------------------------- messages --

  Future<void> _onMessage(dynamic data) async {
    if (data is! String || _disposed) return;
    final Map<String, Object?> message;
    try {
      message = jsonDecode(data) as Map<String, Object?>;
    } on FormatException {
      return;
    }
    switch (message['t']) {
      case 'changes':
        recorder.receive(message['clock'] as String?);
        recorder.syncTime(
          (message['now'] as num?)?.toInt(),
          serverClock: message['clock'] as String?,
        );
        if (message['now'] != null) await recorder.restampAhead();
        final catchUp = message['catchUp'] == true;
        final more = message['more'] == true;
        final upto = (message['upto'] as num?)?.toInt() ?? 0;
        if (catchUp) await _datasetChanged(db, message['dataset']);
        // Broadcasts may arrive before our catch-up finished; only trust
        // their cursor once we're caught up, so no versions are skipped.
        await _applyRows(
          (message['rows'] as List? ?? const []).cast<Map<String, Object?>>(),
          cursor: catchUp || _caughtUp ? upto : null,
        );
        if (catchUp && !more) {
          if (_fullDownload) {
            _fullDownload = false;
            await _setMeta(
              db,
              _downloadedAtKey,
              '${AppDatabase.currentVersion}',
            );
          }
          _caughtUp = true;
          _upgradeRequired = false;
          if (_pending == 0) _holds = 0;
          await offerIfPending(db, repo, recorder);
          _schedulePush(immediate: true);
        }
        _markSyncedIfIdle();
      case 'ack':
        if (message['batchId'] != _inflight) return;
        _ackTimer?.cancel();
        _holds = 0;
        await settleBatch(
          db: db,
          repo: repo,
          recorder: recorder,
          seqs: _inflightSeqs,
          reply: message,
        );
        _inflight = null;
        _schedulePush(immediate: true);
      case 'panopto':
        onPanopto?.call();
      case 'error':
        debugPrint('Sync error: ${message['code']} ${message['message']}');
        if (message['code'] == 'upgrade_required') {
          // Only a newer app helps: ask again in a few hours, not every minute.
          _upgradeRequired = true;
          _hold(
            retryAt: DateTime.now()
                .add(const Duration(hours: 6))
                .millisecondsSinceEpoch,
          );
          return;
        }
        final retryAt = message['retryAt'];
        if (retryAt is num) {
          _hold(retryAt: retryAt.toInt());
        } else if (_inflight != null &&
            (message['code'] == 'bad_message' ||
                message['code'] == 'bad_json')) {
          // The server couldn't read our push: waiting for its ack is
          // pointless. Try again later (backing off), not in a tight loop.
          _hold();
        }
    }
  }

  Future<void> _applyRows(
    List<Map<String, Object?>> rows, {
    required int? cursor,
  }) => applyServerRows(db, repo, rows, cursor: cursor);

  // --------------------------------------------------------------- push --

  void _schedulePush({bool immediate = false}) {
    _pushTimer?.cancel();
    _pushTimer = Timer(
      immediate ? Duration.zero : const Duration(milliseconds: 150),
      () => _enqueue(_pushPending),
    );
  }

  Future<void> _pushPending() async {
    final socket = _socket;
    if (socket == null || !_caughtUp || _inflight != null || _disposed) return;
    final entries = await nextBatch(db);
    if (entries.isEmpty) {
      _markSyncedIfIdle();
      return;
    }
    _inflight = 'b${DateTime.now().microsecondsSinceEpoch}';
    _inflightSeqs = [for (final e in entries) e.seq];
    _emit(SyncPhase.syncing);
    socket.add(
      jsonEncode({
        't': 'push',
        'batchId': _inflight,
        'changes': [for (final e in entries) _changeJson(e)],
      }),
    );
    // A missing ack means the connection is stuck: reconnect and resend.
    _ackTimer?.cancel();
    _ackTimer = Timer(const Duration(seconds: 20), () => socket.close());
  }

  static Map<String, Object?> _changeJson(OutboxEntry e) => {
    'tbl': e.tbl,
    'id': e.rowId,
    'patch': jsonDecode(e.patch),
    'hlc': e.hlc,
    if (e.ifAbsent) 'ifAbsent': true,
  };

  /// Pushes stay well under the server's 1 MB message limit (a bigger one
  /// would be refused, and sent again, forever).
  @visibleForTesting
  static const maxBatchBytes = 512 * 1024;

  /// The oldest changes not refused by the server: at most 500, and at most
  /// [maxBatchBytes] of JSON (always at least one).
  @visibleForTesting
  static Future<List<OutboxEntry>> nextBatch(AppDatabase db) async {
    final entries =
        await (db.select(db.outbox)
              ..where((o) => o.rejected.isNull())
              ..orderBy([(o) => OrderingTerm.asc(o.seq)])
              ..limit(500))
            .get();
    final batch = <OutboxEntry>[];
    var size = 0;
    for (final e in entries) {
      // The patch in UTF-8 (what the socket carries: Hebrew is two bytes a
      // letter), plus the keys and quotes around it.
      size +=
          utf8.encode(e.patch).length +
          e.tbl.length +
          e.rowId.length +
          e.hlc.length +
          64;
      if (batch.isNotEmpty && size > maxBatchBytes) break;
      batch.add(e);
    }
    return batch;
  }

  /// Handles the server's reply to a pushed batch ([seqs], in push order).
  ///
  /// Accepted changes leave the outbox. Refused ones stay, parked with the
  /// reason, so the edit is never lost; a wrong device clock is corrected
  /// and those changes go out again with a new clock. Rows where a pushed
  /// field lost to a newer edit come back corrected.
  @visibleForTesting
  static Future<void> settleBatch({
    required AppDatabase db,
    required ScheduleRepository repo,
    required SyncRecorder recorder,
    required List<int> seqs,
    required Map<String, Object?> reply,
  }) async {
    recorder.receive(reply['clock'] as String?);
    final serverNow = (reply['now'] as num?)?.toInt();
    recorder.syncTime(serverNow, serverClock: reply['clock'] as String?);
    final refused = <int, String>{};
    for (final r in (reply['rejected'] as List? ?? const []).whereType<Map>()) {
      final i = r['i'];
      if (i is int && i >= 0 && i < seqs.length) {
        refused[seqs[i]] = r['reason']?.toString() ?? 'rejected';
      }
    }
    if (refused.isNotEmpty) debugPrint('Sync refused: $refused');
    final accepted = [
      for (final seq in seqs)
        if (!refused.containsKey(seq)) seq,
    ];
    await db.transaction(() async {
      for (final MapEntry(key: seq, value: reason) in refused.entries) {
        await (db.update(db.outbox)..where((o) => o.seq.equals(seq))).write(
          OutboxCompanion(rejected: Value(reason)),
        );
      }
      await recorder.dropReplaced(accepted: accepted);
      await (db.delete(db.outbox)..where((o) => o.seq.isIn(accepted))).go();
    });
    // The clock was just corrected from the server's time.
    final skewed = [
      for (final MapEntry(key: seq, value: reason) in refused.entries)
        if (reason == 'clock_skew' && serverNow != null) seq,
    ];
    if (skewed.isNotEmpty) await recorder.restamp(skewed);
    if (serverNow != null) await recorder.restampAhead();
    final corrections = reply['rows'] ?? reply['corrections'];
    if (corrections is List && corrections.isNotEmpty) {
      await applyServerRows(
        db,
        repo,
        corrections.cast<Map<String, Object?>>(),
        cursor: null,
      );
    }
  }

  /// Saves the server's dataset id. When it differs from the one this
  /// device synced with before (the server's data was reset or restored),
  /// also notes that this device's rows must be offered again
  /// ([offerIfPending], once caught up).
  static Future<void> _datasetChanged(AppDatabase db, Object? dataset) async {
    if (dataset is! String) return;
    await db.transaction(() async {
      final known = await _meta(db, _datasetKey);
      if (known == dataset) return;
      await db
          .into(db.syncMeta)
          .insertOnConflictUpdate(
            SyncMetaCompanion.insert(key: _datasetKey, value: dataset),
          );
      if (known != null) {
        await db
            .into(db.syncMeta)
            .insertOnConflictUpdate(
              SyncMetaCompanion.insert(key: _reofferKey, value: dataset),
            );
      }
    });
  }

  /// First step of a guest's data joining an account, before the account is
  /// attached to this device: notes in the database that every row must be
  /// offered to the account. [offerIfPending] does it, right after that or,
  /// if the app was closed in between, once synced after the next start.
  static Future<void> prepareToJoin(AppDatabase db) => db.transaction(() async {
    // Left by a join that didn't get to its end: older than the rows.
    await db.delete(db.outbox).go();
    await resetCursor(db);
    await _setMeta(db, _reofferKey, 'join');
  });

  /// Removes all of this device's data, to start over from an account's.
  static Future<void> startOver(AppDatabase db, ScheduleRepository repo) =>
      db.transaction(() async {
        await repo.wipeAll();
        await resetCursor(db);
      });

  /// Offers every row of this device to the server ("add only") if joining
  /// an account or a reset of its data asked for it, in the same transaction
  /// that clears the request.
  static Future<void> offerIfPending(
    AppDatabase db,
    ScheduleRepository repo,
    SyncRecorder recorder,
  ) => db.transaction(() async {
    if (await _meta(db, _reofferKey) == null) return;
    await recorder.enqueueAll(repo);
    await (db.delete(
      db.syncMeta,
    )..where((m) => m.key.equals(_reofferKey))).go();
  });

  static Future<String?> _meta(AppDatabase db, String key) async =>
      (await (db.select(
        db.syncMeta,
      )..where((m) => m.key.equals(key))).getSingleOrNull())?.value;

  // -------------------------------------------------------------- state --

  void _markSyncedIfIdle() {
    if (_caughtUp && _inflight == null && _pending == 0) {
      _lastSyncedAt = DateTime.now();
      _emit(SyncPhase.synced);
    } else if (_socket != null) {
      _emit(SyncPhase.syncing);
    }
  }

  void _emit(SyncPhase phase) {
    final next = SyncState(
      phase,
      lastSyncedAt: _lastSyncedAt,
      pending: _pending,
      failed: _failed,
      heldUntil: _held ? _heldUntil : null,
      upgradeRequired: _upgradeRequired,
    );
    if (next == _state || _states.isClosed) return;
    _state = next;
    _states.add(next);
  }

  Future<int> _cursor() async =>
      int.tryParse(await _meta(db, _cursorKey) ?? '') ?? 0;

  /// Where this connection's catch-up starts: the cursor, or 0 while no
  /// complete download happened with this schema ([_downloadedAtKey]).
  Future<int> _catchUpFrom() async {
    final downloaded = int.tryParse(await _meta(db, _downloadedAtKey) ?? '');
    _fullDownload =
        downloaded == null || downloaded < AppDatabase.currentVersion;
    if (!_fullDownload) return _cursor();
    debugPrint(
      'Sync: downloading everything once for schema '
      'v${AppDatabase.currentVersion} (last full download: '
      '${downloaded == null ? 'none recorded' : 'v$downloaded'})',
    );
    return 0;
  }

  static Future<void> _setMeta(AppDatabase db, String key, String value) => db
      .into(db.syncMeta)
      .insertOnConflictUpdate(SyncMetaCompanion.insert(key: key, value: value));

  /// Forgets the server cursor and dataset (after wiping local data or
  /// leaving the account).
  static Future<void> resetCursor(AppDatabase db) =>
      (db.delete(db.syncMeta)..where(
            (m) => m.key.isIn([
              _cursorKey,
              _datasetKey,
              _reofferKey,
              _downloadedAtKey,
            ]),
          ))
          .go();

  // ---------------------------------------------------------- utilities --

  /// Applies server rows as the new base state, re-applying pending local
  /// patches on top, and saves [cursor] in the same transaction.
  static Future<void> applyServerRows(
    AppDatabase db,
    ScheduleRepository repo,
    List<Map<String, Object?>> rows, {
    required int? cursor,
  }) => db.transaction(() async {
    // Pending local patches of these rows, in one query (usually none).
    final pendingByRow = <String, List<OutboxEntry>>{};
    final ids = {for (final row in rows) row['id']! as String}.toList();
    for (var i = 0; i < ids.length; i += 500) {
      final chunk = ids.sublist(i, min(i + 500, ids.length));
      for (final p
          in await (db.select(db.outbox)
                ..where((o) => o.rowId.isIn(chunk))
                ..orderBy([(o) => OrderingTerm.asc(o.seq)]))
              .get()) {
        (pendingByRow['${p.tbl}/${p.rowId}'] ??= []).add(p);
      }
    }
    final merged = <(String, Map<String, Object?>)>[];
    for (final row in rows) {
      final table = row['tbl']! as String;
      final id = row['id']! as String;
      final data = Map<String, Object?>.from(row['data']! as Map);
      for (final p in pendingByRow['$table/$id'] ?? const <OutboxEntry>[]) {
        final patch = Map<String, Object?>.from(jsonDecode(p.patch) as Map);
        if (p.ifAbsent) {
          // The server keeps what it has; only missing fields come from us.
          for (final e in patch.entries) {
            data.putIfAbsent(e.key, () => e.value);
          }
        } else {
          data.addAll(patch);
        }
      }
      merged.add((table, data));
    }
    await repo.applyRemoteRows(merged);
    if (cursor != null) {
      await db
          .into(db.syncMeta)
          .insertOnConflictUpdate(
            SyncMetaCompanion.insert(key: _cursorKey, value: '$cursor'),
          );
    }
  });

  /// One-shot sync over HTTP, for background isolates (notification actions,
  /// home-screen widget) that can't keep a socket open. Does nothing with the
  /// session of another account than the one whose data this is (the app was
  /// closed while signing in to it).
  static Future<void> syncOverHttp({
    required AppDatabase db,
    required ScheduleRepository repo,
    required SyncRecorder recorder,
    required Session session,
  }) async {
    final attached = recorder.prefs.getString(SyncRecorder.attachedAccountKey);
    if (attached != null && attached != session.userId) return;
    final entries = await nextBatch(db);
    var since = int.tryParse(await _meta(db, _cursorKey) ?? '') ?? 0;
    final build = await SyncConfig.appBuild;
    final response = await http
        .post(
          SyncConfig.api('/v1/sync'),
          headers: {
            'Authorization': 'Bearer ${session.token}',
            'content-type': 'application/json',
          },
          body: jsonEncode({
            'since': since,
            'dataset': await _meta(db, _datasetKey),
            'app': ?build,
            'platform': ?SyncConfig.platform,
            'changes': [for (final e in entries) _changeJson(e)],
          }),
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) return;
    final body = jsonDecode(response.body) as Map<String, Object?>;
    await settleBatch(
      db: db,
      repo: repo,
      recorder: recorder,
      seqs: [for (final e in entries) e.seq],
      reply: body,
    );
    await _datasetChanged(db, body['dataset']);
    await applyServerRows(
      db,
      repo,
      (body['rows'] as List? ?? const []).cast<Map<String, Object?>>(),
      cursor: (body['upto'] as num?)?.toInt() ?? since,
    );
    // Pushed on the next sync.
    await offerIfPending(db, repo, recorder);
  }
}
