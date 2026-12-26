// The random sync test: 3 to 5 pretend devices with the app's real sync code
// share one pretend account on the real server code, running on this
// computer. Each run makes up its own events from a seed (edits, deletes,
// restores, lost connections, wrong clocks, closing the app), and then checks
// that every device has the same data and that no change was lost.
//
//   scripts/random_sync_test.sh            100 runs with new seeds
//   scripts/random_sync_test.sh 1000       as many as you like
//   scripts/random_sync_test.sh 1 48213    seed 48213 again
//
// Kept out of test/ because it needs the local server running.
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:leccheck/core/auth/session.dart';
import 'package:leccheck/core/sync/sync_config.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'random_sync.dart';

int _setting(String name, int fallback) =>
    int.tryParse(Platform.environment[name] ?? '') ?? fallback;

void main() {
  final runs = _setting('SYNC_RUNS', 20);
  final firstSeed = _setting('SYNC_SEED', 1);

  /// Runs at the same time, each with its own account: they mostly wait.
  final together = _setting('SYNC_TOGETHER', 6);

  test('devices agree and nothing is lost: seeds $firstSeed to '
      '${firstSeed + runs - 1}', () async {
    if (!SyncConfig.enabled) {
      fail('Run with --dart-define=API_BASE_URL=http://localhost:8787');
    }
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    // The app's own notes about every lost connection say nothing here.
    final print_ = debugPrint;
    debugPrint = (_, {wrapWidth}) {};
    addTearDown(() => debugPrint = print_);

    final failed = <int>[];
    var (next, done, events, changes, cuts) = (firstSeed, 0, 0, 0, 0);
    Future<void> worker() async {
      while (next < firstSeed + runs && failed.length < 5) {
        final seed = next++;
        final plan = SyncPlan(seed);
        final run = SyncRun(plan, await _login('random-$pid-$seed'));
        try {
          await run.go();
        } on Object catch (e, stack) {
          failed.add(seed);
          _say(
            '\nSeed $seed FAILED at event ${run.event}:\n$e\n'
            '${e is SyncProblem ? '' : '$stack\n'}'
            'What happened:\n${run.log.join('\n')}\n'
            'Again: scripts/random_sync_test.sh 1 $seed\n',
          );
        } finally {
          await run.dispose();
        }
        done++;
        events += run.event;
        changes += run.journal.length;
        cuts += run.cutsDone;
        if (runs == 1 && failed.isEmpty) _say(run.log.join('\n'));
        if (done % 50 == 0) _say('$done of $runs runs done');
      }
    }

    final clock = Stopwatch()..start();
    await Future.wait([for (var i = 0; i < together; i++) worker()]);
    _say(
      '$done runs from seed $firstSeed: ${failed.length} failed. $events '
      'events, $changes changes, $cuts lost connections, '
      '${clock.elapsed.inSeconds} s',
    );
    expect(failed, isEmpty, reason: 'seeds that failed');
  }, timeout: Timeout.none);
}

// ignore: avoid_print
void _say(String text) => print(text);

Future<Session> _login(String name) async {
  final response = await http.post(
    SyncConfig.api('/v1/auth/dev'),
    headers: {'content-type': 'application/json'},
    body: jsonEncode({'name': name}),
  );
  expect(response.statusCode, 200, reason: response.body);
  return Session.fromJson(jsonDecode(response.body) as Map<String, Object?>);
}
