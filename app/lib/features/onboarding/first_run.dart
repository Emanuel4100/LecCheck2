import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';

/// What a first setup on this device (since the setup choice, beta.25)
/// leaves for Today. People who set LecCheck up before that see none of it.
abstract final class FirstRun {
  /// Set when "How do you want to add your courses?" is shown.
  static const newKey = 'firstRun.new';

  /// The semester whose past classes Today asks about, and when its courses
  /// were added (ms since the epoch).
  static const pastKey = 'firstRun.pastClasses';
  static const pastAtKey = 'firstRun.pastClassesAt';

  /// The Get started card was closed.
  static const cardKey = 'firstRun.cardClosed';

  /// "My university doesn't use Panopto", on the card.
  static const noPanoptoKey = 'firstRun.noPanopto';
}

/// Classes of [semesterId] that started before [before], the moment its
/// courses were added, are the ones asked about.
typedef PastClassesAsk = ({String semesterId, DateTime before});

/// The semester to ask about: classes that happened before it was set up
/// (it started midway). Null once answered, and on devices set up before.
class PastClassesController extends Notifier<PastClassesAsk?> {
  @override
  PastClassesAsk? build() {
    final prefs = ref.read(sharedPrefsProvider);
    final id = prefs.getString(FirstRun.pastKey);
    final at = prefs.getInt(FirstRun.pastAtKey);
    if (id == null || at == null) return null;
    return (semesterId: id, before: DateTime.fromMillisecondsSinceEpoch(at));
  }

  /// After a first setup adds [semesterId]'s courses.
  void ask(String semesterId) {
    final prefs = ref.read(sharedPrefsProvider);
    if (!(prefs.getBool(FirstRun.newKey) ?? false)) return;
    final now = ref.read(minuteClockProvider).value ?? DateTime.now();
    prefs
      ..setString(FirstRun.pastKey, semesterId)
      ..setInt(FirstRun.pastAtKey, now.millisecondsSinceEpoch);
    state = (semesterId: semesterId, before: now);
  }

  /// Answered: Today doesn't ask again.
  void done() {
    ref.read(sharedPrefsProvider)
      ..remove(FirstRun.pastKey)
      ..remove(FirstRun.pastAtKey);
    state = null;
  }
}

final pastClassesProvider =
    NotifierProvider<PastClassesController, PastClassesAsk?>(
      PastClassesController.new,
    );

/// The classes to ask about, newest first: in the semester shown, still to
/// mark, started before its courses were added, and not going on now.
/// Empty when there's nothing to ask (also a semester that hadn't started).
final pastClassesToAskProvider = Provider<List<String>>((ref) {
  final ask = ref.watch(pastClassesProvider);
  if (ask == null || ask.semesterId != ref.watch(currentSemesterIdProvider)) {
    return const [];
  }
  final index = ref.watch(occurrenceIndexProvider);
  final now = ref.watch(nowNextProvider);
  return [
    for (final id in ref.watch(needsMarkingProvider).items)
      if (id != now && (index.byId[id]?.start.isBefore(ask.before) ?? false))
        id,
  ];
});
