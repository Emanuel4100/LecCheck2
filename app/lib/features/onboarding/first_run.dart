import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';

/// What a first setup on this device (since the setup choice, beta.25)
/// leaves for Today. People who set LecCheck up before that see none of it.
abstract final class FirstRun {
  /// Set when "How do you want to add your courses?" is shown.
  static const newKey = 'firstRun.new';

  /// The semester whose past classes Today asks about.
  static const pastKey = 'firstRun.pastClasses';
}

/// The semester to ask about: classes that happened before it was set up
/// (it started midway). Null once answered, and on devices set up before.
class PastClassesController extends Notifier<String?> {
  @override
  String? build() => ref.read(sharedPrefsProvider).getString(FirstRun.pastKey);

  /// After a first setup adds [semesterId]'s courses.
  void ask(String semesterId) {
    final prefs = ref.read(sharedPrefsProvider);
    if (!(prefs.getBool(FirstRun.newKey) ?? false)) return;
    prefs.setString(FirstRun.pastKey, semesterId);
    state = semesterId;
  }

  /// Answered: Today doesn't ask again.
  void done() {
    ref.read(sharedPrefsProvider).remove(FirstRun.pastKey);
    state = null;
  }
}

final pastClassesProvider = NotifierProvider<PastClassesController, String?>(
  PastClassesController.new,
);
