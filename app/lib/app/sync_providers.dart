import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/auth/auth_service.dart';
import '../core/auth/session.dart';
import '../core/backup/snapshot_service.dart';
import '../core/dev/dev_log.dart';
import '../core/sync/sync_config.dart';
import '../core/sync/sync_engine.dart';
import '../core/sync/sync_recorder.dart';
import '../domain/local_date.dart';
import '../domain/schedule_types.dart';
import 'providers.dart';

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

/// Whether this build syncs at all ([SyncConfig.enabled], set at build
/// time); a provider so tests can turn it on.
final syncConfiguredProvider = Provider<bool>((ref) => SyncConfig.enabled);

/// The account whose data this device holds (persisted). While set, every
/// local change is recorded for sync — even when signed out with "keep on
/// this device", so those edits sync when the same account signs in again.
class AttachedAccountController extends Notifier<String?> {
  static const _key = SyncRecorder.attachedAccountKey;

  @override
  String? build() => ref.read(sharedPrefsProvider).getString(_key);

  Future<void> attach(String userId) {
    state = userId;
    return ref.read(sharedPrefsProvider).setString(_key, userId);
  }

  Future<void> detach() {
    state = null;
    return ref.read(sharedPrefsProvider).remove(_key);
  }
}

final attachedAccountProvider =
    NotifierProvider<AttachedAccountController, String?>(
      AttachedAccountController.new,
    );

final syncRecorderProvider = Provider<SyncRecorder?>((ref) {
  if (!ref.watch(syncConfiguredProvider) ||
      ref.watch(attachedAccountProvider) == null) {
    return null;
  }
  return SyncRecorder(
    db: ref.watch(databaseProvider),
    prefs: ref.watch(sharedPrefsProvider),
  );
});

enum SignOutMode { keepData, removeData }

/// Signing in on a device with data made while signed out, into an account
/// that has data too.
enum JoinChoice {
  /// Only the account's data: this device's goes to an automatic backup.
  useAccount,

  /// This device's data joins the account's.
  keepBoth,
}

/// How a sign-in went, for the page that started it.
enum SignInResult {
  cancelled,

  /// A new account and an empty device: set up a semester.
  newAccount,

  /// This device is empty and the account's data is on its way
  /// ([restoreProvider] says when it's here).
  restoring,

  /// This device keeps its data (and gets the account's).
  joined,
}

/// Waiting for an account's data after signing in on an empty device. Kept
/// here, not in the Welcome page, so it survives the page being rebuilt
/// (switching accounts empties the device and shows Welcome again).
enum RestorePhase {
  idle,
  waiting,

  /// The first sync brought no semesters: set one up.
  empty,

  /// No first sync within 30 seconds, or the account's deleted data couldn't
  /// be brought back (offline, server busy).
  failed,
}

class RestoreController extends Notifier<RestorePhase> {
  @override
  RestorePhase build() => RestorePhase.idle;

  void wait() => state = RestorePhase.waiting;

  void reset() => state = RestorePhase.idle;

  void fail() => state = RestorePhase.failed;

  /// The first sync finished (or timed out, when [synced] is false).
  void firstSync({required bool synced, required bool hasSemesters}) {
    if (state != RestorePhase.waiting) return;
    state = !synced
        ? RestorePhase.failed
        : hasSemesters
        ? RestorePhase.idle
        : RestorePhase.empty;
  }
}

final restoreProvider = NotifierProvider<RestoreController, RestorePhase>(
  RestoreController.new,
);

/// Set when a sign-in brought semesters from the account: the app then asks
/// which one to open (or to start a new one).
class SemesterChoiceController extends Notifier<bool> {
  @override
  bool build() => false;

  void ask() => state = true;

  void clear() => state = false;
}

final semesterChoiceProvider = NotifierProvider<SemesterChoiceController, bool>(
  SemesterChoiceController.new,
);

/// Waits for the sync engine's first sync: true once it's done, false after
/// [timeout] or without an engine. Replaced in tests.
final firstSyncProvider = Provider<Future<bool> Function(Duration timeout)>(
  (ref) => (timeout) async {
    final engine = ref.read(syncEngineProvider);
    if (engine == null) return false;
    try {
      await engine.states
          .firstWhere((s) => s.phase == SyncPhase.synced)
          .timeout(timeout);
      return true;
    } on Object {
      return false;
    }
  },
);

/// "Sync now" for [AuthController], which can't read the engine itself (the
/// engine depends on it): false when not everything was sent, or without an
/// engine.
final syncNowProvider = Provider<Future<bool> Function()>(
  (ref) =>
      () async => await ref.read(syncEngineProvider)?.syncNow() ?? false,
);

/// The semester running on [today], otherwise the latest one ([semesters] is
/// sorted newest first).
SemesterInfo? pickSemester(List<SemesterInfo> semesters, LocalDate today) =>
    semesters.where((s) => today.isWithin(s.start, s.end)).firstOrNull ??
    semesters.firstOrNull;

class AuthController extends AsyncNotifier<Session?> {
  AuthService get _auth => ref.read(authServiceProvider);

  /// How long to wait before reading the saved sign-in again, each time the
  /// storage doesn't answer.
  @visibleForTesting
  static var retryWaits = const [
    Duration(milliseconds: 500),
    Duration(milliseconds: 1500),
    Duration(seconds: 3),
  ];

  @override
  Future<Session?> build() async {
    if (!ref.watch(syncConfiguredProvider)) return null;
    final session = await _loadSaved();
    if (session == null) return null;
    // Another account's sign-in than the one whose data is here: the app was
    // closed while signing in asked about replacing it (or two installs share
    // one keyring). Syncing would put this data into that account.
    final attached = ref.read(attachedAccountProvider);
    if (attached != null && attached != session.userId) {
      DevLog.add('Sign-in saved is for another account: not used');
      return null;
    }
    final renewed = await _auth
        .renewIfNeeded(session)
        .timeout(const Duration(seconds: 10), onTimeout: () => session);
    if (renewed == null) {
      await _auth.clear('the server refused to renew it');
      return null;
    }
    // A sign-in saved without this device's data: the data folder is new or
    // was removed while the keyring kept the sign-in (the Flatpak finds the
    // one of the version it replaced, where there's no Secret portal).
    // Nothing would sync without an attached account. An empty device takes
    // the account's data, like signing in; one with data of its own stays
    // signed out, so signing in asks about keeping both (issue #2).
    if (ref.read(attachedAccountProvider) == null) {
      if ((await ref.read(repositoryProvider).semesters()).isNotEmpty) {
        DevLog.add('Sign-in saved, but this device has other data: not used');
        return null;
      }
      DevLog.add('Sign-in saved without data here: restoring the account');
      await ref.read(attachedAccountProvider.notifier).attach(renewed.userId);
      ref.read(restoreProvider.notifier).wait();
      // Once the session is the state, so the sync engine runs.
      Timer.run(() => _afterFirstSync(const {}));
    }
    return renewed;
  }

  /// The saved session. Linux sometimes came up signed out with the sign-in
  /// still saved: reading the keyring failed, and that looked like Guest
  /// mode. Now a read that fails is tried again, and one that still fails
  /// leaves [SessionUnreadable] (Account offers Retry); nothing is removed.
  /// A missing sign-in on a device that holds an account's data is read
  /// once more too.
  Future<Session?> _loadSaved() async {
    var lookedTwice = false;
    for (var attempt = 0; ; attempt++) {
      try {
        final session = await _auth.load();
        if (session == null &&
            !lookedTwice &&
            ref.read(attachedAccountProvider) != null) {
          lookedTwice = true;
          await Future<void>.delayed(retryWaits.first);
          continue;
        }
        DevLog.add(
          session == null
              ? 'Sign-in: none saved${lookedTwice ? ' (read twice)' : ''}'
              : 'Sign-in: loaded',
        );
        return session;
      } on SessionUnreadable catch (e) {
        DevLog.add('Sign-in unreadable (try ${attempt + 1}): ${e.error}');
        if (attempt >= retryWaits.length) rethrow;
        await Future<void>.delayed(retryWaits[attempt]);
      }
    }
  }

  /// Signs in and attaches the account to this device. Asks first, through
  /// the callbacks, whenever data could be mixed or replaced:
  ///
  /// - Data from a *different* account is only replaced after
  ///   [confirmReplace] (v1 silently pushed it into the new account), and a
  ///   snapshot of it is kept.
  /// - Data made while signed out, when the account has data too:
  ///   [chooseJoin] picks the account's only (this device's goes to a
  ///   snapshot) or both. Without that question every new device added its
  ///   setup semester to the account (issue #2).
  /// - An empty account whose data was deleted in the last 30 days:
  ///   [offerRestore] can bring it back.
  /// - The same account again: edits made while signed out sync normally.
  ///
  /// When the server can't say what the account holds (offline, an older
  /// server), the device's data joins the account, as before: nothing is
  /// lost.
  ///
  /// The app can be closed at any step (test_sync/guest_join_test.dart does
  /// it at every one): each leaves the device either as it was, signed out,
  /// or in a state the next start or sign-in carries on from.
  ///
  /// [notBroughtBack] is called when the deleted data was wanted and couldn't
  /// come back; Settings → Account still offers it.
  Future<SignInResult> signIn({
    required Future<bool> Function() confirmReplace,
    required Future<JoinChoice?> Function(AccountSummary account, int local)
    chooseJoin,
    required Future<bool> Function(DateTime deletedAt) offerRestore,
    void Function()? notBroughtBack,
    String? devName,
  }) async {
    final session = devName == null
        ? await _auth.signInWithGoogle()
        : await _auth.signInDev(devName);
    final summary = await _auth.accountSummary(session);
    final attached = ref.read(attachedAccountProvider);
    final repo = ref.read(repositoryProvider);
    final db = ref.read(databaseProvider);
    final accounts = ref.read(attachedAccountProvider.notifier);
    final snapshots = ref.read(snapshotServiceProvider);
    final local = await repo.semesters();
    var bringBack = false;

    // This device's data joins the account.
    Future<void> join() async {
      // The account's version of a row wins (a guest can have the same rows
      // from a backup file), so what is here now is kept in a backup.
      try {
        await snapshots.take(SnapshotReason.beforeSignIn);
      } on Object catch (e) {
        DevLog.add('No backup before signing in: $e');
      }
      await SyncEngine.prepareToJoin(db);
      await accounts.attach(session.userId);
      final recorder = ref.read(syncRecorderProvider);
      if (recorder != null) await SyncEngine.offerIfPending(db, repo, recorder);
    }

    Future<SignInResult> cancel() async {
      await _auth.clear('sign-in cancelled');
      return SignInResult.cancelled;
    }

    if (attached != null && attached != session.userId) {
      if (!await confirmReplace()) return cancel();
      await snapshots.take(SnapshotReason.beforeAccountSwitch);
      await SyncEngine.startOver(db, repo);
      await accounts.attach(session.userId);
    } else if (attached == null) {
      if (summary != null && summary.semesters > 0 && local.isNotEmpty) {
        switch (await chooseJoin(summary, local.length)) {
          case null:
            return cancel();
          case JoinChoice.useAccount:
            await snapshots.take(SnapshotReason.beforeSignIn);
            await SyncEngine.startOver(db, repo);
            await accounts.attach(session.userId);
          case JoinChoice.keepBoth:
            await join();
        }
      } else {
        final deletedAt = summary?.deletedAt;
        if (summary != null && summary.semesters == 0 && deletedAt != null) {
          bringBack = await offerRestore(deletedAt);
        }
        await join();
      }
    }

    final before = {for (final s in await repo.semesters()) s.id};
    final expectData = summary == null || summary.semesters > 0 || bringBack;
    final result = before.isNotEmpty
        ? SignInResult.joined
        : expectData
        ? SignInResult.restoring
        : SignInResult.newAccount;
    if (result == SignInResult.restoring) {
      ref.read(restoreProvider.notifier).wait();
    }
    // On an empty device before the first sync, which then brings it. With
    // data here, after it: what is on the server by then stays as it is, so
    // the deleted copy can't replace what changed here since.
    _bringBack = bringBack && before.isEmpty;
    if (_bringBack && !await _restoreFirst(session)) {
      state = AsyncData(session);
      ref.read(restoreProvider.notifier).fail();
      return result;
    }
    state = AsyncData(session);
    unawaited(
      _afterFirstSync(
        before,
        bringBack: bringBack && before.isNotEmpty,
        notBroughtBack: notBroughtBack,
      ),
    );
    return result;
  }

  /// The account's deleted data is wanted on this empty device and isn't
  /// back yet.
  bool _bringBack = false;

  Future<bool> _restoreFirst(Session session) async {
    try {
      await _auth.restoreDeleted(session);
      _bringBack = false;
      return true;
    } on Object catch (e) {
      DevLog.add('Deleted data not brought back: $e');
      return false;
    }
  }

  /// After the first sync of a sign-in: tells a waiting Welcome page whether
  /// the account had semesters, and asks which semester to open when the
  /// account brought some. Until then, the one running today is shown.
  Future<void> _afterFirstSync(
    Set<String> before, {
    bool bringBack = false,
    void Function()? notBroughtBack,
  }) async {
    final synced = await ref.read(firstSyncProvider)(
      const Duration(seconds: 30),
    );
    if (!ref.mounted) return;
    if (bringBack) {
      try {
        await restoreDeleted();
        await ref.read(syncNowProvider)();
      } on Object catch (e) {
        DevLog.add('Deleted data not brought back: $e');
        notBroughtBack?.call();
      }
      if (!ref.mounted) return;
    }
    // A fresh query: the semester list provider may not have caught up with
    // the rows the sync just wrote (it used to send accounts with data to
    // the setup form).
    final semesters = await ref.read(repositoryProvider).semesters();
    if (!ref.mounted) return;
    final restored = [
      for (final s in semesters)
        if (!before.contains(s.id)) s,
    ];
    final pick = pickSemester(restored, LocalDate.today());
    if (pick != null) {
      ref.read(activeSemesterChoiceProvider.notifier).select(pick.id);
      ref.read(semesterChoiceProvider.notifier).ask();
    }
    ref
        .read(restoreProvider.notifier)
        .firstSync(synced: synced, hasSemesters: semesters.isNotEmpty);
  }

  /// Try again (Welcome), when the account's data didn't arrive in time.
  Future<void> retryRestore() async {
    ref.read(restoreProvider.notifier).wait();
    final session = state.value;
    if (_bringBack && session != null && !await _restoreFirst(session)) {
      ref.read(restoreProvider.notifier).fail();
      return;
    }
    await ref.read(syncNowProvider)();
    await _afterFirstSync(const {});
  }

  /// Brings back what "Delete cloud data" removed (within 30 days); it then
  /// syncs down. Returns how many rows came back. The server leaves rows it
  /// has alone, so this device's changes are sent first: throws when they
  /// can't be.
  Future<int> restoreDeleted() async {
    final session = state.value;
    if (session == null) return 0;
    if (!await ref.read(syncNowProvider)()) {
      throw const AuthException('not_synced');
    }
    return _auth.restoreDeleted(session);
  }

  /// Signs out. With [SignOutMode.keepData] the device stays attached to the
  /// account: edits keep queueing (nothing unsynced is dropped) and sync when
  /// the account signs in again. [SignOutMode.removeData] saves a snapshot
  /// first, then removes the data.
  Future<void> signOut(SignOutMode mode) async {
    if (mode == SignOutMode.removeData) {
      await ref
          .read(snapshotServiceProvider)
          .take(SnapshotReason.beforeSignOut);
    }
    await _auth.clear('signed out (${mode.name})');
    state = const AsyncData(null);
    if (mode == SignOutMode.removeData) {
      // First, so closing the app here never leaves it as guest data.
      await SyncEngine.startOver(
        ref.read(databaseProvider),
        ref.read(repositoryProvider),
      );
      await _detach();
    }
  }

  /// Leaves the account; the data here becomes guest data.
  Future<void> _detach() async {
    final db = ref.read(databaseProvider);
    await ref.read(attachedAccountProvider.notifier).detach();
    await SyncEngine.resetCursor(db);
    await db.delete(db.outbox).go();
  }

  Future<void> signOutEverywhere() async {
    final session = state.value;
    if (session == null) return;
    await _auth.signOutEverywhere(session);
    await signOut(SignOutMode.keepData);
  }

  /// Deletes the cloud copy (the server keeps it restorable for 30 days);
  /// local data stays as guest data.
  Future<void> deleteCloudData() async {
    final session = state.value;
    if (session == null) return;
    await _auth.deleteAccount(session);
    await signOut(SignOutMode.keepData);
    await _detach();
  }

  /// Renews the token if it's a week old (the sync engine asks before each
  /// connection). Null if the server revoked the session.
  Future<Session?> renew(Session session) async {
    final renewed = await _auth.renewIfNeeded(session);
    if (renewed != null &&
        renewed.token != session.token &&
        state.value?.userId == renewed.userId) {
      state = AsyncData(renewed);
    }
    return renewed;
  }

  /// The server revoked this session (e.g. "sign out everywhere" elsewhere);
  /// [reason] says how the engine found out.
  void sessionRevoked(String reason) {
    unawaited(_auth.clear('revoked: $reason'));
    state = const AsyncData(null);
  }
}

final authProvider = AsyncNotifierProvider<AuthController, Session?>(
  AuthController.new,
  // [AuthController.build] tries again itself. Riverpod's own retries kept
  // it loading for ~40 s, which Account showed as Guest mode.
  retry: (_, _) => null,
);

/// What the signed-in account holds, for Settings → Account (asked each time
/// it's shown; null when signed out or the server can't say).
final accountSummaryProvider = FutureProvider.autoDispose<AccountSummary?>((
  ref,
) async {
  final userId = ref.watch(authProvider.select((s) => s.value?.userId));
  final session = ref.read(authProvider).value;
  if (userId == null || session == null) return null;
  return ref.read(authServiceProvider).accountSummary(session);
});

/// The server said the account's Panopto vault or a pairing request
/// changed (over live sync).
final panoptoNudgesProvider = Provider<StreamController<void>>((ref) {
  final controller = StreamController<void>.broadcast();
  ref.onDispose(controller.close);
  return controller;
});

/// Where to sync, if not the configured server (tests).
final syncSocketProvider = Provider<Uri?>((ref) => null);

/// Runs while signed in; null otherwise. Rebuilt when the account changes,
/// not when its token is renewed (the engine renews it itself).
final syncEngineProvider = Provider<SyncEngine?>((ref) {
  final userId = ref.watch(authProvider.select((s) => s.value?.userId));
  final session = ref.read(authProvider).value;
  final recorder = ref.watch(syncRecorderProvider);
  if (userId == null || session == null || recorder == null) return null;
  // Not before the database opened: with data from a newer LecCheck, every
  // connection would fail after reaching the server.
  if (ref.watch(databaseCheckProvider).value != DatabaseCheck.ok) return null;
  final engine = SyncEngine(
    db: ref.watch(databaseProvider),
    repo: ref.watch(repositoryProvider),
    recorder: recorder,
    session: session,
    onSessionRevoked: (reason) =>
        ref.read(authProvider.notifier).sessionRevoked(reason),
    renew: (s) => ref.read(authProvider.notifier).renew(s),
    onPanopto: () => ref.read(panoptoNudgesProvider).add(null),
    socketUri: ref.watch(syncSocketProvider),
  )..start();
  ref.onDispose(engine.dispose);
  return engine;
});

/// Changes waiting to sync, and refused ones, straight from the outbox:
/// also while signed out, when there's no engine (or sync state) at all.
final outboxCountsProvider = StreamProvider<({int pending, int refused})>((
  ref,
) {
  final db = ref.watch(databaseProvider);
  return db
      .customSelect(
        'SELECT COUNT(*) - COUNT(rejected) AS pending, COUNT(rejected) AS '
        'refused FROM outbox',
        readsFrom: {db.outbox},
      )
      .watch()
      .map(
        (rows) => (
          pending: rows.first.read<int>('pending'),
          refused: rows.first.read<int>('refused'),
        ),
      );
});

/// "Sync now" (Account, the cloud icon, Ctrl+R): what its animation shows.
enum ManualSync { idle, running, done, failed }

/// Runs "Sync now" and keeps its result up long enough to be seen: the
/// spin lasts at least [minSpin], the result [showResult].
class ManualSyncController extends Notifier<ManualSync> {
  @visibleForTesting
  static var minSpin = const Duration(milliseconds: 700);
  @visibleForTesting
  static var showResult = const Duration(seconds: 2);

  Timer? _reset;

  @override
  ManualSync build() {
    ref.onDispose(() => _reset?.cancel());
    return ManualSync.idle;
  }

  Future<void> run() async {
    final engine = ref.read(syncEngineProvider);
    if (engine == null || state == ManualSync.running) return;
    _reset?.cancel();
    state = ManualSync.running;
    final (ok, _) = await (
      engine.syncNow(),
      Future<void>.delayed(minSpin),
    ).wait;
    if (!ref.mounted) return;
    state = ok ? ManualSync.done : ManualSync.failed;
    _reset = Timer(showResult, () => state = ManualSync.idle);
  }
}

final manualSyncProvider = NotifierProvider<ManualSyncController, ManualSync>(
  ManualSyncController.new,
);

final syncStateProvider = StreamProvider<SyncState?>((ref) {
  final engine = ref.watch(syncEngineProvider);
  return engine == null ? Stream.value(null) : engine.states;
});
