import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/occurrence.dart';

/// What a first setup on this device (since the setup choice, beta.25)
/// leaves for Today. People who set LecCheck up before that see none of it.
abstract final class FirstRun {
  /// Set when "How do you want to add your courses?" is shown.
  static const newKey = 'firstRun.new';

  /// Before 2.3.0: the semester whose past classes Today asked about after a
  /// first setup, and when its courses were added (ms since the epoch).
  /// Read once into [PastClassesController.key].
  static const pastKey = 'firstRun.pastClasses';
  static const pastAtKey = 'firstRun.pastClassesAt';

  /// The Get started card was closed.
  static const cardKey = 'firstRun.cardClosed';

  /// "My university doesn't use Panopto", on the card.
  static const noPanoptoKey = 'firstRun.noPanopto';
}

/// The classes of one semester that happened before their course was added
/// to LecCheck: Home asks once what to do with them.
class PastClassesAsk {
  const PastClassesAsk({this.added = const {}, this.allBefore});

  /// Course id → when it was added (on this device): its classes that
  /// started before then.
  final Map<String, DateTime> added;

  /// Asked before 2.3.0, after a first setup: every course's classes that
  /// started before this.
  final DateTime? allBefore;

  bool covers(Occurrence session) {
    final before = added[session.courseId] ?? allBefore;
    return before != null && session.start.isBefore(before);
  }

  /// The latest moment it covers, to forget asks nobody answered in a year.
  DateTime? get latest => [
    ?allBefore,
    ...added.values,
  ].fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);

  Map<String, Object?> toJson() => {
    'added': {
      for (final MapEntry(:key, :value) in added.entries)
        key: value.millisecondsSinceEpoch,
    },
    if (allBefore != null) 'all': allBefore!.millisecondsSinceEpoch,
  };

  static PastClassesAsk? fromJson(Object? json) {
    if (json is! Map) return null;
    final added = json['added'];
    final all = json['all'];
    return PastClassesAsk(
      added: {
        if (added is Map)
          for (final MapEntry(:key, :value) in added.entries)
            if (key is String && value is int)
              key: DateTime.fromMillisecondsSinceEpoch(value),
      },
      allBefore: all is int ? DateTime.fromMillisecondsSinceEpoch(all) : null,
    );
  }
}

/// Classes that already happened when their course was added (a semester
/// that started earlier, a course added late), by semester id. Each
/// semester's are asked about once, on Home, when it's the one shown.
class PastClassesController extends Notifier<Map<String, PastClassesAsk>> {
  static const key = 'pastClasses.asks';

  /// Asks nobody answered are forgotten after this.
  static const _keep = Duration(days: 365);

  @override
  Map<String, PastClassesAsk> build() {
    final prefs = ref.read(sharedPrefsProvider);
    final asks = <String, PastClassesAsk>{};
    try {
      final json = jsonDecode(prefs.getString(key) ?? '{}');
      if (json is Map) {
        for (final MapEntry(:key, :value) in json.entries) {
          if (PastClassesAsk.fromJson(value) case final ask?
              when key is String) {
            asks[key] = ask;
          }
        }
      }
    } on FormatException {
      // Unreadable: nothing to ask.
    }
    // Asked by a version before 2.3.0, after a first setup.
    final id = prefs.getString(FirstRun.pastKey);
    final at = prefs.getInt(FirstRun.pastAtKey);
    if (id != null && at != null) {
      asks[id] = PastClassesAsk(
        added: asks[id]?.added ?? const {},
        allBefore: DateTime.fromMillisecondsSinceEpoch(at),
      );
      _save(asks);
      prefs
        ..remove(FirstRun.pastKey)
        ..remove(FirstRun.pastAtKey);
    }
    return asks;
  }

  void _save(Map<String, PastClassesAsk> asks) {
    final prefs = ref.read(sharedPrefsProvider);
    if (asks.isEmpty) {
      prefs.remove(key);
    } else {
      prefs.setString(
        key,
        jsonEncode({
          for (final MapEntry(:key, :value) in asks.entries)
            key: value.toJson(),
        }),
      );
    }
  }

  /// [courseIds] were just added to [semesterId]: Home asks about their
  /// classes that already happened, if any did.
  void ask(String semesterId, Iterable<String> courseIds) {
    if (courseIds.isEmpty) return;
    final now = ref.read(minuteClockProvider).value ?? DateTime.now();
    final old = state[semesterId];
    final asks = {
      for (final MapEntry(:key, :value) in state.entries)
        if (value.latest?.isAfter(now.subtract(_keep)) ?? false) key: value,
      semesterId: PastClassesAsk(
        added: {...?old?.added, for (final id in courseIds) id: now},
        allBefore: old?.allBefore,
      ),
    };
    _save(asks);
    state = asks;
  }

  /// Answered for [semesterId]: Home doesn't ask again.
  void done(String semesterId) {
    if (!state.containsKey(semesterId)) return;
    final asks = {...state}..remove(semesterId);
    _save(asks);
    state = asks;
  }
}

final pastClassesProvider =
    NotifierProvider<PastClassesController, Map<String, PastClassesAsk>>(
      PastClassesController.new,
    );

/// The classes to ask about, newest first: in the semester shown, still to
/// mark, started before their course was added, and not going on now.
/// Empty when there's nothing to ask (also courses added before their
/// first class).
final pastClassesToAskProvider = Provider<List<String>>((ref) {
  final semester = ref.watch(currentSemesterIdProvider);
  final ask = ref.watch(pastClassesProvider.select((a) => a[semester]));
  if (ask == null) return const [];
  final index = ref.watch(occurrenceIndexProvider);
  final now = ref.watch(nowNextProvider);
  return [
    for (final id in ref.watch(needsMarkingProvider).items)
      if (id != now)
        if (index.byId[id] case final session? when ask.covers(session)) id,
  ];
});
