// Pretend devices for the tests against a local server: only the database and
// the sync engine, without the app's sign-in (see guest_join_test.dart).
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/core/auth/session.dart';
import 'package:leccheck/core/db/app_database.dart';
import 'package:leccheck/core/db/schedule_repository.dart';
import 'package:leccheck/core/sync/sync_config.dart';
import 'package:leccheck/core/sync/sync_engine.dart';
import 'package:leccheck/core/sync/sync_recorder.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Device {
  Device._(this.db, this.repo, this.recorder);

  final AppDatabase db;
  final ScheduleRepository repo;
  final SyncRecorder recorder;
  SyncEngine? engine;

  static Future<Device> create(String node) async {
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(),
    );
    await prefs.setString('sync.node', node);
    await prefs.remove('sync.hlc');
    final db = AppDatabase(NativeDatabase.memory());
    final repo = ScheduleRepository(db);
    final recorder = SyncRecorder(db: db, prefs: prefs);
    repo.recorder = recorder;
    return Device._(db, repo, recorder);
  }

  void connect(Session session) {
    engine = SyncEngine(
      db: db,
      repo: repo,
      recorder: recorder,
      session: session,
      watchLifecycle: false,
    )..start();
  }

  Future<void> disconnect() async {
    await engine?.dispose();
    engine = null;
  }
}

Future<Session> devLogin(String name) async {
  final client = HttpClient();
  final request = await client.postUrl(SyncConfig.api('/v1/auth/dev'));
  request.headers.contentType = ContentType.json;
  request.write(jsonEncode({'name': name}));
  final response = await request.close();
  final body = await response.transform(utf8.decoder).join();
  client.close();
  expect(response.statusCode, 200, reason: body);
  return Session.fromJson(jsonDecode(body) as Map<String, Object?>);
}

/// Polls until [check] passes (real time, up to 5 s).
Future<void> eventually(Future<bool> Function() check, String what) async {
  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (DateTime.now().isBefore(deadline)) {
    if (await check()) return;
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  fail('Timed out waiting for: $what');
}
