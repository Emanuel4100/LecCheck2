import 'dart:async';

import '../domain/occurrence.dart';
import '../domain/recording_match.dart';

/// When to look again for a class's recording after it ended: Panopto needs
/// a while to process one.
const afterClassChecks = [
  Duration(minutes: 15),
  Duration(minutes: 30),
  Duration(hours: 1),
  Duration(hours: 2),
];

/// What [AfterClassLooks.planFor] found: the checks due now (a session and
/// the check's index in [afterClassChecks]) and when the next one is.
class AfterClassPlan {
  const AfterClassPlan(this.due, this.next);
  final List<(Occurrence, int)> due;
  final DateTime? next;
}

/// Panopto recordings: looks at a course's new recordings 15 minutes after
/// one of its classes ends, and again at 30 minutes, 1 hour and 2 hours
/// while that class has no link. Only while the app runs (a timer), on a
/// device connected to Panopto, with "Look after each class" on.
class AfterClassLooks {
  AfterClassLooks({
    required this.sessions,
    required this.look,
    required this.enabled,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// The sessions of the last day whose courses may be looked for.
  final Future<List<Occurrence>> Function() sessions;

  /// Looks at a course's new recordings; false when it couldn't (another
  /// look was running).
  final Future<bool> Function(String courseId) look;
  final bool Function() enabled;
  final DateTime Function() _clock;

  /// Checks done per session id (how many of [afterClassChecks]).
  final _done = <String, int>{};
  Timer? _timer;
  bool _running = false;
  bool _again = false;

  /// Waits this long before trying a look that couldn't run.
  static const retry = Duration(minutes: 1);

  /// Runs the looks due now and sets a timer for the next. Returns when
  /// the next one is due (null: none, or off).
  Future<DateTime?> tick() async {
    if (_running) {
      _again = true;
      return null;
    }
    _running = true;
    _timer?.cancel();
    _timer = null;
    try {
      DateTime? next;
      do {
        _again = false;
        next = await _runDue();
      } while (_again);
      if (enabled()) {
        // Tomorrow's classes are planned after midnight.
        final now = _clock();
        final tomorrow = DateTime(now.year, now.month, now.day + 1, 0, 1);
        if (next == null || next.isAfter(tomorrow)) next = tomorrow;
        final wait = next.difference(_clock());
        _timer = Timer(wait.isNegative ? Duration.zero : wait, () {
          unawaited(tick());
        });
      }
      return next;
    } finally {
      _running = false;
    }
  }

  void dispose() => _timer?.cancel();

  Future<DateTime?> _runDue() async {
    if (!enabled()) return null;
    final plan = planFor(await sessions(), _done, _clock());
    final byCourse = <String, List<(Occurrence, int)>>{};
    for (final d in plan.due) {
      byCourse.putIfAbsent(d.$1.courseId, () => []).add(d);
    }
    var blocked = false;
    for (final MapEntry(key: courseId, value: due) in byCourse.entries) {
      if (!enabled()) return null;
      if (!await look(courseId)) {
        blocked = true;
        continue;
      }
      for (final (s, i) in due) {
        _done[s.id] = i + 1;
      }
    }
    if (byCourse.isEmpty) return plan.next;
    // Again: links found meanwhile drop their class's later checks.
    final now = _clock();
    final after = planFor(await sessions(), _done, now);
    final soon = blocked || after.due.isNotEmpty ? now.add(retry) : null;
    return switch ((after.next, soon)) {
      (final a?, final b?) => a.isBefore(b) ? a : b,
      (final a, final b) => a ?? b,
    };
  }

  /// The checks due at [now] for [sessions] still waiting for a link, after
  /// [done] checks of each, and the next one (also of classes not over
  /// yet). After a long absence only a session's latest due check runs;
  /// past the last check (plus 15 minutes) nothing does.
  static AfterClassPlan planFor(
    Iterable<Occurrence> sessions,
    Map<String, int> done,
    DateTime now,
  ) {
    final due = <(Occurrence, int)>[];
    DateTime? next;
    const grace = Duration(minutes: 15);
    for (final s in sessions) {
      if (!RecordingMatcher.willWait(s)) continue;
      final end = s.end;
      if (now.isAfter(end.add(afterClassChecks.last + grace))) continue;
      final from = done[s.id] ?? 0;
      var latest = -1;
      for (var i = from; i < afterClassChecks.length; i++) {
        if (!end.add(afterClassChecks[i]).isAfter(now)) latest = i;
      }
      if (latest >= 0) due.add((s, latest));
      final after = latest >= 0 ? latest + 1 : from;
      for (var i = after; i < afterClassChecks.length; i++) {
        final at = end.add(afterClassChecks[i]);
        if (at.isAfter(now)) {
          if (next == null || at.isBefore(next)) next = at;
          break;
        }
      }
    }
    return AfterClassPlan(due, next);
  }
}
