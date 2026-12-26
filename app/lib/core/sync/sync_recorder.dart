import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../db/app_database.dart';
import '../db/schedule_repository.dart';
import 'hlc.dart';

/// Turns every local change into an outbox entry stamped with a hybrid
/// logical clock. Installed on the repository whenever an account is attached
/// to this device, even before the network connects, so no edit is missed.
class SyncRecorder implements ChangeRecorder {
  /// [wallClock]: this device's clock (ms), where a test sets it wrong.
  SyncRecorder({
    required this.db,
    required this.prefs,
    int Function()? wallClock,
  }) : clock = HlcClock(
         node: _nodeId(prefs),
         last: _lastClock(prefs),
         wallClock: wallClock,
       )..offsetMs = prefs.getInt(_offsetKey) ?? 0;

  final AppDatabase db;
  final SharedPreferencesWithCache prefs;
  final HlcClock clock;

  /// Preference holding the account whose data this device keeps.
  static const attachedAccountKey = 'sync.userId';

  static const _nodeKey = 'sync.node';
  static const _clockKey = 'sync.hlc';
  static const _offsetKey = 'sync.clockOffset';

  static String _nodeId(SharedPreferencesWithCache prefs) {
    final existing = prefs.getString(_nodeKey);
    if (existing != null) return existing;
    final random = Random.secure();
    final node = List.generate(
      16,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
    prefs.setString(_nodeKey, node);
    return node;
  }

  static Hlc? _lastClock(SharedPreferencesWithCache prefs) {
    return _parse(prefs.getString(_clockKey));
  }

  static Hlc? _parse(String? packed) {
    if (packed == null) return null;
    try {
      return Hlc.parse(packed);
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> record(
    String table,
    String rowId,
    Map<String, Object?> patch, {
    bool ifAbsent = false,
  }) async {
    await db
        .into(db.outbox)
        .insert(
          OutboxCompanion.insert(
            tbl: table,
            rowId: rowId,
            patch: jsonEncode(patch),
            hlc: _stamp(),
            ifAbsent: Value(ifAbsent),
          ),
        );
  }

  String _stamp() {
    final stamp = clock.tick().pack();
    prefs.setString(_clockKey, stamp);
    return stamp;
  }

  /// Adopts the server's time (see [HlcClock.correct]); [serverClock] is the
  /// newest clock it took.
  void syncTime(int? serverNow, {String? serverClock}) {
    if (serverNow == null) return;
    clock.correct(serverNow, serverClock: _parse(serverClock));
    prefs.setInt(_offsetKey, clock.offsetMs);
    prefs.setString(_clockKey, clock.last.pack());
  }

  /// Gives outbox entries a new clock and queues them again (after the
  /// server refused them, e.g. for a wrong device clock).
  ///
  /// The new clock is newer than edits queued after the entry, so it would
  /// win over them on the server. Fields such a later edit also sets are
  /// left to that edit (the user's newest value); an entry with nothing
  /// left is removed.
  Future<void> restamp(Iterable<int> seqs) => db.transaction(() async {
    for (final seq in seqs) {
      final entry = await (db.select(
        db.outbox,
      )..where((o) => o.seq.equals(seq))).getSingleOrNull();
      if (entry == null) continue;
      final later =
          await (db.select(db.outbox)..where(
                (o) =>
                    o.tbl.equals(entry.tbl) &
                    o.rowId.equals(entry.rowId) &
                    o.seq.isBiggerThanValue(seq) &
                    o.ifAbsent.equals(false),
              ))
              .get();
      final patch = Map<String, Object?>.from(jsonDecode(entry.patch) as Map);
      for (final e in later) {
        (jsonDecode(e.patch) as Map).keys.forEach(patch.remove);
      }
      final update = db.update(db.outbox)..where((o) => o.seq.equals(seq));
      if (patch.isEmpty) {
        await (db.delete(db.outbox)..where((o) => o.seq.equals(seq))).go();
      } else {
        await update.write(
          OutboxCompanion(
            hlc: Value(_stamp()),
            rejected: const Value(null),
            patch: later.isEmpty
                ? const Value.absent()
                : Value(jsonEncode(patch)),
          ),
        );
      }
    }
  });

  /// After the clock stepped back ([syncTime]): gives waiting changes that
  /// are still ahead of it a new clock, in the order they were made. The
  /// server might take their old one by the time they are sent, and they
  /// would win over changes made since then.
  Future<void> restampAhead() => db.transaction(() async {
    final last = clock.last.pack();
    final ahead =
        await (db.select(db.outbox)
              ..where(
                (o) => o.rejected.isNull() & o.hlc.isBiggerThanValue(last),
              )
              ..orderBy([(o) => OrderingTerm.asc(o.seq)]))
            .get();
    if (ahead.isNotEmpty) await restamp([for (final e in ahead) e.seq]);
  });

  /// Before the [accepted] changes leave the outbox: takes the fields they
  /// set out of older changes of the same rows that the server refused (now,
  /// or in an earlier push). The accepted one is the user's newest value,
  /// and a refused one sent again gets a new clock, so it would win over it.
  Future<void> dropReplaced({
    required Iterable<int> accepted,
  }) => db.transaction(() async {
    final refused = await (db.select(
      db.outbox,
    )..where((o) => o.rejected.isNotNull())).get();
    if (refused.isEmpty) return;
    final newer = await (db.select(
      db.outbox,
    )..where((o) => o.seq.isIn(accepted) & o.ifAbsent.equals(false))).get();
    for (final entry in refused) {
      final patch = Map<String, Object?>.from(jsonDecode(entry.patch) as Map);
      final before = patch.length;
      for (final e in newer) {
        if (e.seq > entry.seq && e.tbl == entry.tbl && e.rowId == entry.rowId) {
          (jsonDecode(e.patch) as Map).keys.forEach(patch.remove);
        }
      }
      if (patch.length == before) continue;
      if (patch.isEmpty) {
        await (db.delete(
          db.outbox,
        )..where((o) => o.seq.equals(entry.seq))).go();
      } else {
        await (db.update(db.outbox)..where((o) => o.seq.equals(entry.seq)))
            .write(OutboxCompanion(patch: Value(jsonEncode(patch))));
      }
    }
  });

  /// Retries every change the server refused.
  Future<void> retryRejected() async {
    final parked = await (db.select(
      db.outbox,
    )..where((o) => o.rejected.isNotNull())).get();
    await restamp([for (final e in parked) e.seq]);
  }

  /// Moves this device's clock past a clock seen from the server.
  void receive(String? packed) {
    final remote = _parse(packed);
    if (remote == null) return;
    clock.receive(remote);
    prefs.setString(_clockKey, clock.last.pack());
  }

  /// Offers every live local row to the account — used when guest data joins
  /// an account, or the server's copy was reset. Only fills what the server
  /// doesn't have, so this device's copy never overwrites newer edits or
  /// brings back rows deleted elsewhere.
  Future<void> enqueueAll(ScheduleRepository repo) async {
    final tables = await repo.exportRows();
    await db.transaction(() async {
      for (final MapEntry(key: table, value: rows) in tables.entries) {
        for (final row in rows) {
          await record(table, row['id']! as String, row, ifAbsent: true);
        }
      }
    });
  }
}
