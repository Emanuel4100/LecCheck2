import 'dart:async';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/backup/snapshot_service.dart';
import '../core/db/app_database.dart';
import '../core/db/database_file.dart';
import '../core/db/schedule_repository.dart';
import '../domain/attendance_stats.dart';
import '../domain/local_date.dart';
import '../domain/occurrence.dart';
import '../domain/occurrence_engine.dart';
import '../domain/requirements.dart';
import '../domain/schedule_types.dart';
import '../domain/semester_calendar.dart';
import '../domain/semester_data.dart';
import 'sync_providers.dart';
import 'theme/colors.dart';

/// A list with value equality, so providers returning lists only notify
/// listeners when the contents actually change.
@immutable
class EqList<T> {
  const EqList(this.items);
  final List<T> items;

  static const _eq = ListEquality<Object?>();

  @override
  bool operator ==(Object other) =>
      other is EqList<T> && _eq.equals(other.items, items);

  @override
  int get hashCode => _eq.hash(items);
}

// ---------------------------------------------------------------- storage --

/// Overridden in `main()` with the instance loaded before `runApp`.
final sharedPrefsProvider = Provider<SharedPreferencesWithCache>(
  (ref) => throw UnimplementedError('sharedPrefsProvider not overridden'),
);

/// The tab LecCheck opens on, on this device (0 is Today).
class StartTabController extends Notifier<int> {
  static const _key = 'startup.tab';
  static const _tabs = 4;

  @override
  int build() {
    final tab = ref.read(sharedPrefsProvider).getInt(_key) ?? 0;
    return tab >= 0 && tab < _tabs ? tab : 0;
  }

  void set(int tab) {
    ref.read(sharedPrefsProvider).setInt(_key, tab);
    state = tab;
  }
}

final startTabProvider = NotifierProvider<StartTabController, int>(
  StartTabController.new,
);

/// Reception hours show on Week and can be added (on this device).
class ReceptionHoursController extends Notifier<bool> {
  static const _key = 'week.receptionHours';

  @override
  bool build() => ref.read(sharedPrefsProvider).getBool(_key) ?? false;

  void set(bool on) {
    ref.read(sharedPrefsProvider).setBool(_key, on);
    state = on;
  }
}

final receptionHoursProvider = NotifierProvider<ReceptionHoursController, bool>(
  ReceptionHoursController.new,
);

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// How opening the database went.
enum DatabaseCheck {
  ok,

  /// A newer LecCheck wrote it ([NewerDatabase]): nothing reads or writes it,
  /// and the app shows only the page that asks to update.
  newer,

  /// SQLite says the file is damaged. The app shows only the recovery page.
  damaged,

  /// It didn't open for another reason (a full disk, a failed upgrade): the
  /// recovery page too, starting with Try again.
  failed,
}

/// Opens the database (running its upgrade), checks it, and says how it
/// went. The check reads the whole file at every start: about 1 ms for a
/// degree's worth of data. Drift's isolate hands the app its own exception,
/// so the file itself is read to tell why it didn't open.
final databaseCheckProvider = FutureProvider<DatabaseCheck>((ref) async {
  final db = ref.watch(databaseProvider);
  try {
    final rows = await db.customSelect('PRAGMA quick_check(1)').get();
    final result = rows.first.data.values.first;
    if (result == 'ok') return DatabaseCheck.ok;
    debugPrint('Database damaged: $result');
    return DatabaseCheck.damaged;
  } on Object catch (e) {
    final fault = await DatabaseFile.diagnose();
    debugPrint('Database did not open (${fault.name}): $e');
    return switch (fault) {
      DatabaseFault.newer => DatabaseCheck.newer,
      DatabaseFault.damaged => DatabaseCheck.damaged,
      DatabaseFault.other => DatabaseCheck.failed,
    };
  }
}, retry: (_, _) => null);

final repositoryProvider = Provider<ScheduleRepository>((ref) {
  final repo = ScheduleRepository(ref.watch(databaseProvider));
  // Record changes for sync whenever an account is attached to this device.
  ref.listen(
    syncRecorderProvider,
    (_, recorder) => repo.recorder = recorder,
    fireImmediately: true,
  );
  return repo;
});

/// Automatic local backups, in the app's support directory.
final snapshotServiceProvider = Provider<SnapshotService>(
  (ref) => SnapshotService(
    ref.watch(repositoryProvider),
    () async =>
        Directory('${(await getApplicationSupportDirectory()).path}/snapshots'),
  ),
);

/// Deleted semesters and courses that can still be restored.
final recentlyDeletedProvider = StreamProvider<List<DeletedItem>>(
  (ref) => ref.watch(repositoryProvider).watchRecentlyDeleted(),
);

// ------------------------------------------------------------- appearance --

@immutable
class AppearanceSettings {
  const AppearanceSettings({
    this.preset = ThemePreset.paper,
    this.mode = ThemeMode.system,
    this.pureBlack = false,
    this.localeCode,
    this.customSeed,
  });

  final ThemePreset preset;

  /// The color picked for [ThemePreset.custom] (ARGB), kept when another
  /// preset is chosen so Custom comes back the same.
  final int? customSeed;

  Color? get customColor => customSeed == null ? null : Color(customSeed!);
  final ThemeMode mode;
  final bool pureBlack;

  /// `null` = follow the device.
  final String? localeCode;

  Locale? get locale => localeCode == null ? null : Locale(localeCode!);

  AppearanceSettings copyWith({
    ThemePreset? preset,
    ThemeMode? mode,
    bool? pureBlack,
    String? Function()? localeCode,
    int? customSeed,
  }) => AppearanceSettings(
    preset: preset ?? this.preset,
    mode: mode ?? this.mode,
    pureBlack: pureBlack ?? this.pureBlack,
    localeCode: localeCode == null ? this.localeCode : localeCode(),
    customSeed: customSeed ?? this.customSeed,
  );

  @override
  bool operator ==(Object other) =>
      other is AppearanceSettings &&
      other.preset == preset &&
      other.mode == mode &&
      other.pureBlack == pureBlack &&
      other.localeCode == localeCode &&
      other.customSeed == customSeed;

  @override
  int get hashCode =>
      Object.hash(preset, mode, pureBlack, localeCode, customSeed);
}

class AppearanceController extends Notifier<AppearanceSettings> {
  static const _preset = 'appearance.preset';
  static const _mode = 'appearance.mode';
  static const _black = 'appearance.pureBlack';
  static const _custom = 'appearance.customSeed';
  static const _locale = localeKey;

  /// The app's language ('en', 'he', or none for the system's).
  static const localeKey = 'appearance.locale';

  SharedPreferencesWithCache get _prefs => ref.read(sharedPrefsProvider);

  @override
  AppearanceSettings build() {
    _moveOldTheme();
    return _saved();
  }

  /// Amber and Sunset (until 2.5.0-beta) are the custom color now. Saved, so
  /// the color stays in Custom after another theme is picked.
  void _moveOldTheme() {
    final color = ThemePreset.customBefore[_prefs.getString(_preset)];
    if (color == null) return;
    _prefs.setInt(_custom, color);
    _prefs.setString(_preset, ThemePreset.custom.name);
  }

  AppearanceSettings _saved() => AppearanceSettings(
    preset: ThemePreset.fromName(_prefs.getString(_preset)),
    mode: ThemeMode.values.firstWhere(
      (m) => m.name == _prefs.getString(_mode),
      orElse: () => ThemeMode.system,
    ),
    pureBlack: _prefs.getBool(_black) ?? false,
    localeCode: _prefs.getString(_locale),
    customSeed: _prefs.getInt(_custom),
  );

  void setPreset(ThemePreset preset) {
    state = state.copyWith(preset: preset);
    _prefs.setString(_preset, preset.name);
  }

  /// Picks [ThemePreset.custom] with [seed] as its color.
  void setCustom(Color seed) {
    final argb = seed.toARGB32();
    state = state.copyWith(preset: ThemePreset.custom, customSeed: argb);
    _prefs.setInt(_custom, argb);
    _prefs.setString(_preset, ThemePreset.custom.name);
  }

  void setMode(ThemeMode mode) {
    state = state.copyWith(mode: mode);
    _prefs.setString(_mode, mode.name);
  }

  void setPureBlack(bool value) {
    state = state.copyWith(pureBlack: value);
    _prefs.setBool(_black, value);
  }

  void setLocale(String? code) {
    state = state.copyWith(localeCode: () => code);
    if (code == null) {
      _prefs.remove(_locale);
    } else {
      _prefs.setString(_locale, code);
    }
  }
}

final appearanceProvider =
    NotifierProvider<AppearanceController, AppearanceSettings>(
      AppearanceController.new,
    );

// --------------------------------------------------------------- semester --

final semestersProvider = StreamProvider<List<SemesterInfo>>(
  (ref) => ref.watch(repositoryProvider).watchSemesters(),
);

/// The semester chosen on this device (persisted); may be stale.
class ActiveSemesterController extends Notifier<String?> {
  static const _key = key;

  /// The chosen semester's id.
  static const key = 'semester.active';

  @override
  String? build() => ref.read(sharedPrefsProvider).getString(_key);

  void select(String id) {
    state = id;
    ref.read(sharedPrefsProvider).setString(_key, id);
  }
}

final activeSemesterChoiceProvider =
    NotifierProvider<ActiveSemesterController, String?>(
      ActiveSemesterController.new,
    );

/// The semester the app shows: the chosen one if it still exists, otherwise
/// the most recent.
final currentSemesterIdProvider = Provider<String?>((ref) {
  final chosen = ref.watch(activeSemesterChoiceProvider);
  final semesters = ref.watch(semestersProvider).value ?? const [];
  if (semesters.any((s) => s.id == chosen)) return chosen;
  return semesters.firstOrNull?.id;
});

final semesterDataProvider = StreamProvider<SemesterData?>((ref) {
  final id = ref.watch(currentSemesterIdProvider);
  if (id == null) return Stream.value(null);
  return ref.watch(repositoryProvider).watchSemesterData(id);
});

final semesterProvider = Provider<SemesterInfo?>(
  (ref) => ref.watch(semesterDataProvider.select((d) => d.value?.semester)),
);

final calendarProvider = Provider<SemesterCalendar?>((ref) {
  final semester = ref.watch(semesterProvider);
  return semester == null ? null : SemesterCalendar(semester);
});

final coursesProvider = Provider<EqList<CourseInfo>>(
  (ref) => EqList(
    ref.watch(semesterDataProvider.select((d) => d.value?.courses)) ?? const [],
  ),
);

final courseProvider = Provider.family<CourseInfo?, String>(
  (ref, id) => ref.watch(
    coursesProvider.select((c) => c.items.firstWhereOrNull((x) => x.id == id)),
  ),
);

final meetingProvider = Provider.family<MeetingRule?, String>(
  (ref, id) =>
      ref.watch(semesterDataProvider.select((d) => d.value?.meeting(id))),
);

/// Why [date] has no classes: the label of its no-class day ('' without
/// one, null when it isn't one).
final noClassLabelProvider = Provider.family<String?, LocalDate>(
  (ref, date) => ref.watch(
    semesterDataProvider.select((d) {
      final labels = [
        for (final r in d.value?.noClassRanges ?? const <NoClassRange>[])
          if (r.contains(date)) r.label,
      ];
      if (labels.isEmpty) return null;
      return labels.firstWhere((l) => l.isNotEmpty, orElse: () => '');
    }),
  ),
);

/// Every class of [date] was canceled by hand, without making it a day off.
final dayCanceledProvider = Provider.family<bool, LocalDate>((ref, date) {
  final day = ref.watch(occurrenceIndexProvider).onDay(date);
  return day.isNotEmpty &&
      day.every((o) => o.explicitStatus == AttendanceStatus.canceled);
});

final occurrenceIndexProvider = Provider<OccurrenceIndex>((ref) {
  final data = ref.watch(semesterDataProvider).value;
  if (data == null) return OccurrenceIndex.empty;
  return OccurrenceEngine.expand(
    semester: data.semester,
    meetings: data.meetings,
    overrides: data.overrides,
    noClassRanges: data.noClassRanges,
  );
});

/// The reception hours on a day, when they're shown: not on days off.
final receptionOnDayProvider = Provider.family<EqList<MeetingRule>, LocalDate>((
  ref,
  day,
) {
  final data = ref.watch(semesterDataProvider).value;
  if (data == null ||
      !ref.watch(receptionHoursProvider) ||
      data.noClassRanges.any((r) => r.contains(day))) {
    return EqList(const []);
  }
  return EqList([
    for (final m in data.meetings)
      if (m.type == SessionType.reception &&
          OccurrenceEngine.datesFor(m, data.semester).contains(day))
        m,
  ]);
});

final sessionProvider = Provider.family<Occurrence?, String>(
  (ref, id) => ref.watch(occurrenceIndexProvider.select((i) => i.byId[id])),
);

final userPrefsProvider = StreamProvider<UserPrefs>(
  (ref) => ref.watch(repositoryProvider).watchUserPrefs(),
);

// ------------------------------------------------------------------ clock --

/// The wall clock; replaced in tests.
final wallClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Wall clock truncated to the minute; ticks on every minute boundary, and
/// when the app comes back: Dart timers don't count time asleep, so after a
/// night with the phone locked Today showed yesterday for up to a minute.
final minuteClockProvider = StreamProvider<DateTime>((ref) {
  final clock = ref.watch(wallClockProvider);
  DateTime truncate(DateTime t) =>
      DateTime(t.year, t.month, t.day, t.hour, t.minute);
  final controller = StreamController<DateTime>();
  Timer? timer;
  void schedule() {
    timer?.cancel();
    final now = clock();
    controller.add(truncate(now));
    final next = truncate(now).add(const Duration(minutes: 1));
    timer = Timer(next.difference(now), schedule);
  }

  final lifecycle = AppLifecycleListener(onResume: schedule, onShow: schedule);
  schedule();
  ref.onDispose(() {
    timer?.cancel();
    lifecycle.dispose();
    controller.close();
  });
  return controller.stream;
});

/// The minute clock, or the wall clock before its first tick (not
/// `DateTime.now`, so tests and screenshots that set the clock get theirs).
DateTime _nowOf(Ref ref) =>
    ref.watch(minuteClockProvider).value ?? ref.watch(wallClockProvider)();

/// Changes once a day.
final todayProvider = Provider<LocalDate>(
  (ref) => LocalDate.fromDateTime(_nowOf(ref)),
);

// ------------------------------------------------------- derived slices --

/// Started sessions still pending, newest first.
final needsMarkingProvider = Provider<EqList<String>>((ref) {
  final index = ref.watch(occurrenceIndexProvider);
  final now = _nowOf(ref);
  return EqList([
    for (final o in AttendanceStats.needsMarking(index.all, now)) o.id,
  ]);
});

final dayIdsProvider = Provider.family<EqList<String>, LocalDate>(
  (ref, day) => EqList([
    for (final o in ref.watch(occurrenceIndexProvider).onDay(day)) o.id,
  ]),
);

/// The session in progress, or else the next one to start (today or later).
final nowNextProvider = Provider<String?>((ref) {
  final index = ref.watch(occurrenceIndexProvider);
  final now = _nowOf(ref);
  final today = LocalDate.fromDateTime(now);
  Occurrence? next;
  for (final o in index.between(today, today.addDays(14))) {
    if (o.isCanceled) continue;
    if (o.isInProgress(now)) return o.id;
    if (!o.hasStarted(now)) {
      next ??= o;
    }
  }
  return next?.id;
});

@immutable
class CourseSummary {
  const CourseSummary({
    required this.attended,
    required this.decided,
    required this.nextSessionId,
    required this.requirements,
  });

  /// Started sessions marked Attended (recordings and summaries aren't).
  final int attended;

  /// Attended, watched, read the summary or missed ([StatusCounts.decided]).
  final int decided;
  final String? nextSessionId;
  final EqList<RequirementProgress> requirements;

  /// Attended out of [decided]: the course's ring.
  double? get progress => decided == 0 ? null : attended / decided;

  /// The requirement closest to failing, if any.
  RequirementProgress? get worstRequirement => requirements.items.isEmpty
      ? null
      : requirements.items.reduce((a, b) => a.slack <= b.slack ? a : b);

  @override
  bool operator ==(Object other) =>
      other is CourseSummary &&
      other.attended == attended &&
      other.decided == decided &&
      other.nextSessionId == nextSessionId &&
      other.requirements == requirements;

  @override
  int get hashCode =>
      Object.hash(attended, decided, nextSessionId, requirements);
}

final courseSummaryProvider = Provider.family<CourseSummary, String>((
  ref,
  courseId,
) {
  final index = ref.watch(occurrenceIndexProvider);
  final requirements = ref.watch(
    semesterDataProvider.select(
      (d) => EqList(d.value?.requirementsOf(courseId) ?? const []),
    ),
  );
  final now = _nowOf(ref);
  final sessions = index.forCourse(courseId);
  final counts = StatusCounts.of(AttendanceStats.started(sessions, now));
  final next = sessions.firstWhereOrNull(
    (o) => !o.hasStarted(now) && !o.isCanceled,
  );
  return CourseSummary(
    attended: counts.attended,
    decided: counts.decided,
    nextSessionId: next?.id,
    requirements: EqList([
      for (final r in requirements.items) evaluateRequirement(r, sessions),
    ]),
  );
});
