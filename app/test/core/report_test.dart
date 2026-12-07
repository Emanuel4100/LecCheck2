import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:leccheck/core/report/report_sender.dart';
import 'package:leccheck/features/settings/report_page.dart';

void main() {
  late Directory dir;
  late List<Map<String, Object?>> received;
  late http.Response Function() answer;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('reports');
    addTearDown(() => dir.deleteSync(recursive: true));
    received = [];
    answer = () => http.Response('{"ok":true}', 201);
  });

  ReportSender sender() => ReportSender(
    endpoint: Uri.parse('https://sync.test/v1/reports'),
    directory: () async => dir,
    client: () => MockClient((request) async {
      received.add(jsonDecode(request.body) as Map<String, Object?>);
      return answer();
    }),
  );

  File queue() => File('${dir.path}/${ReportSender.fileName}');

  const report = {'description': 'Reminders stopped', 'platform': 'android'};

  test('sends a report', () async {
    expect(await sender().send(report), ReportResult.sent);
    expect(received, [report]);
    expect(queue().existsSync(), isFalse);
  });

  test(
    'keeps it when the server or GitHub is down, and sends it later',
    () async {
      answer = () => http.Response('{"error":"unavailable"}', 503);
      expect(await sender().send(report), ReportResult.queued);
      expect(queue().existsSync(), isTrue);

      answer = () => http.Response('{"ok":true}', 201);
      expect(await sender().flush(), 1);
      expect(queue().existsSync(), isFalse);
      expect(received, [report, report]);
    },
  );

  test('keeps it while offline', () async {
    final offline = ReportSender(
      endpoint: Uri.parse('https://sync.test/v1/reports'),
      directory: () async => dir,
      client: () =>
          MockClient((_) async => throw http.ClientException('offline')),
    );
    expect(await offline.send(report), ReportResult.queued);
    expect(await offline.flush(), 0);
    expect(queue().existsSync(), isTrue);
  });

  test('says why the server refused, and drops it: sending it again would not help', () async {
    answer = () => http.Response('{"error":"rate_limited"}', 429);
    expect(await sender().send(report), ReportResult.tooMany);
    answer = () => http.Response('{"error":"reports_unavailable"}', 503);
    expect(await sender().send(report), ReportResult.off);
    answer = () => http.Response('{"error":"bad_report"}', 400);
    expect(await sender().send(report), ReportResult.refused);
    answer = () => http.Response('{"error":"too_large"}', 413);
    expect(await sender().send(report), ReportResult.refused);
    expect(queue().existsSync(), isFalse);
  });

  group('status', () {
    late List<http.Request> asked;
    ReportSender statusSender(Future<http.Response> Function() reply) =>
        ReportSender(
          endpoint: Uri.parse('https://sync.test/v1/reports'),
          directory: () async => dir,
          client: () => MockClient((request) {
            asked.add(request);
            return reply();
          }),
        );
    setUp(() => asked = []);

    test('asks the server whether reports are on', () async {
      final on = statusSender(
        () async => http.Response('{"available":true}', 200),
      );
      expect(await on.status(), isTrue);
      expect(asked.single.method, 'GET');
      expect(asked.single.url.path, '/v1/reports');
      final off = statusSender(
        () async => http.Response('{"available":false}', 200),
      );
      expect(await off.status(), isFalse);
    });

    test('is unknown on an older server or offline', () async {
      expect(
        await statusSender(() async => http.Response('Not Found', 404))
            .status(),
        isNull,
      );
      expect(
        await statusSender(() async => throw http.ClientException('offline'))
            .status(),
        isNull,
      );
      expect(await ReportSender(directory: () async => dir).status(), isNull);
    });
  });

  group('fitReport', () {
    test('leaves a small report alone', () {
      final small = {
        ...report,
        'diagnostics': 'LecCheck 2.2.0\n\nLog (newest last):\na\nb',
      };
      expect(fitReport(small), small);
    });

    test('shortens long lines and drops the oldest log lines', () {
      final log = [for (var i = 0; i < 200; i++) 'line $i ${'x' * 1000}'];
      final big = {
        'description': 'd' * 9000,
        'diagnostics': [
          'LecCheck 2.2.0 (37)',
          'OS: linux',
          '',
          'Log (newest last):',
          ...log,
        ].join('\n'),
      };
      final fitted = fitReport(big);
      final description = fitted['description']! as String;
      expect(description.length, maxReportDescription);
      expect(description, endsWith('…'));
      final diagnostics = fitted['diagnostics']! as String;
      expect(diagnostics.length, lessThanOrEqualTo(maxReportDiagnostics));
      final lines = diagnostics.split('\n');
      // The device details stay; the newest log line stays.
      expect(lines.take(4), [
        'LecCheck 2.2.0 (37)',
        'OS: linux',
        '',
        'Log (newest last):',
      ]);
      expect(lines.last, startsWith('line 199 '));
      expect(lines[4], isNot(startsWith('line 0 ')));
      expect(lines.every((l) => l.length <= maxReportLine), isTrue);
      // What goes over the wire fits the server's 64 KB.
      expect(utf8.encode(jsonEncode(fitted)).length, lessThan(64 * 1024));
    });

    test('is what gets sent', () async {
      await sender().send({'description': 'x', 'diagnostics': 'y' * 1000});
      expect((received.single['diagnostics']! as String).length, maxReportLine);
    });
  });

  test('a build without a server refuses at once', () async {
    final none = ReportSender(directory: () async => dir);
    expect(await none.send(report), ReportResult.refused);
  });

  test('the preview shows every field that is sent', () {
    final preview = reportPreview({
      'appVersion': '2.0.0-beta.5',
      'contact': '',
      'description': 'Reminders stopped',
      'diagnostics': 'Log:\nline',
    });
    expect(
      preview,
      'appVersion: 2.0.0-beta.5\ndescription: Reminders stopped\n\nLog:\nline',
    );
  });
}
