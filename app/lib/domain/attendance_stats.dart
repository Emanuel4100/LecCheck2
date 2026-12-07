import 'occurrence.dart';
import 'schedule_types.dart';

/// Per-status counts with the derived progress percentages.
class StatusCounts {
  StatusCounts([Map<AttendanceStatus, int>? counts]) : _counts = counts ?? {};

  /// Sessions left out of attendance ([Occurrence.excluded]) aren't counted.
  factory StatusCounts.of(Iterable<Occurrence> sessions) {
    final counts = <AttendanceStatus, int>{};
    for (final o in sessions) {
      if (o.excluded) continue;
      counts.update(o.status, (n) => n + 1, ifAbsent: () => 1);
    }
    return StatusCounts(counts);
  }

  final Map<AttendanceStatus, int> _counts;

  int operator [](AttendanceStatus status) => _counts[status] ?? 0;

  /// Sessions you were in: the main number, never mixed with recordings.
  int get attended => this[AttendanceStatus.attended];

  /// Watched recordings and read summaries.
  int get caughtUp =>
      this[AttendanceStatus.watched] + this[AttendanceStatus.summary];

  /// Attended or caught up: the "with recordings" number.
  int get present =>
      this[AttendanceStatus.attended] +
      this[AttendanceStatus.watched] +
      this[AttendanceStatus.summary];

  /// Denominator of the progress percentage (same formula as v1):
  /// skipped and canceled sessions don't count either way.
  int get decided => present + this[AttendanceStatus.missed];

  int get total => _counts.values.fold(0, (a, b) => a + b);

  /// Attended out of [decided], 0..1, or `null` before anything was decided.
  double? get attendedProgress => decided == 0 ? null : attended / decided;

  /// [present] out of [decided] (attended, watched or read the summary),
  /// 0..1, or `null` before anything was decided.
  double? get progress => decided == 0 ? null : present / decided;
}

/// Every counted class of a semester split by what happened: the Stats bar.
/// Excluded and canceled sessions aren't in it.
class SemesterBar {
  SemesterBar({
    required this.marked,
    required this.notMarked,
    required this.toCome,
    this.canceled = 0,
  });

  /// Sessions with a status other than pending (future ones marked ahead
  /// included).
  final StatusCounts marked;

  /// Started and still pending.
  final int notMarked;

  /// Not started yet and pending.
  final int toCome;

  /// Canceled sessions (holidays included), shown apart: not in [total].
  final int canceled;

  int get total => marked.total + notMarked + toCome;
}

abstract final class AttendanceStats {
  /// Sessions that have started by [now] — the only ones that can be marked
  /// for real.
  static Iterable<Occurrence> started(
    Iterable<Occurrence> sessions,
    DateTime now,
  ) => sessions.where((o) => o.hasStarted(now));

  /// Started sessions still waiting for a status, newest first (the class you
  /// just left is at the top). Includes sessions in progress.
  static List<Occurrence> needsMarking(
    Iterable<Occurrence> chronological,
    DateTime now,
  ) => started(chronological, now)
      .where((o) => o.status == AttendanceStatus.pending)
      .toList()
      .reversed
      .toList();

  /// Missed sessions that have a recording to catch up on.
  static List<Occurrence> catchUp(Iterable<Occurrence> chronological) => [
    for (final o in chronological)
      if (o.status == AttendanceStatus.missed &&
          (o.recordingUrl?.isNotEmpty ?? false))
        o,
  ];

  static Map<SessionType, StatusCounts> byType(
    Iterable<Occurrence> sessions,
    DateTime now,
  ) => _groupCounts(started(sessions, now), (o) => o.type);

  /// The Stats bar over [sessions] (the whole semester).
  static SemesterBar semesterBar(Iterable<Occurrence> sessions, DateTime now) {
    final marked = <AttendanceStatus, int>{};
    var notMarked = 0;
    var toCome = 0;
    var canceled = 0;
    for (final o in sessions) {
      if (o.excluded) continue;
      if (o.isCanceled) {
        canceled++;
        continue;
      }
      if (o.status != AttendanceStatus.pending) {
        marked.update(o.status, (n) => n + 1, ifAbsent: () => 1);
      } else if (o.hasStarted(now)) {
        notMarked++;
      } else {
        toCome++;
      }
    }
    return SemesterBar(
      marked: StatusCounts(marked),
      notMarked: notMarked,
      toCome: toCome,
      canceled: canceled,
    );
  }

  /// A course's sessions by type, each in date order, for its record of
  /// squares: the whole semester, with canceled and excluded sessions
  /// (they're drawn too). Types follow [SessionType.values].
  static Map<SessionType, List<Occurrence>> record(
    Iterable<Occurrence> chronological,
  ) {
    final byType = <SessionType, List<Occurrence>>{};
    for (final o in chronological) {
      (byType[o.type] ??= []).add(o);
    }
    return {for (final t in SessionType.values) t: ?byType[t]};
  }

  static Map<K, StatusCounts> _groupCounts<K>(
    Iterable<Occurrence> sessions,
    K Function(Occurrence) key,
  ) {
    final groups = <K, List<Occurrence>>{};
    for (final o in sessions) {
      (groups[key(o)] ??= []).add(o);
    }
    return {for (final e in groups.entries) e.key: StatusCounts.of(e.value)};
  }
}
