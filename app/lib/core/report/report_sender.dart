import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../sync/sync_config.dart';

/// What happened to a bug report.
enum ReportResult {
  /// Filed.
  sent,

  /// Kept on the device; sent again at the next start or return to the app.
  queued,

  /// Reports are switched off on the server (no GitHub token).
  off,

  /// This device sent the most reports allowed today.
  tooMany,

  /// Not a report the server takes (or this build has no server).
  refused,
}

/// The longest log line a report keeps, and the most diagnostics and
/// description: together well under the server's 64 KB.
const maxReportLine = 400;
const maxReportDiagnostics = 40000;
const maxReportDescription = 5000;

/// [report] cut to fit the server's limits: long lines shortened, and the
/// oldest log lines left out first (the device details above the log stay).
Map<String, Object?> fitReport(Map<String, Object?> report) {
  String cut(String text, int max) =>
      text.length <= max ? text : '${text.substring(0, max - 1)}…';
  final description = report['description'];
  final diagnostics = report['diagnostics'];
  return {
    ...report,
    if (description is String)
      'description': cut(description, maxReportDescription),
    if (diagnostics is String) 'diagnostics': _fitDiagnostics(diagnostics),
  };
}

String _fitDiagnostics(String text) {
  final lines = [
    for (final line in text.split('\n'))
      line.length <= maxReportLine
          ? line
          : '${line.substring(0, maxReportLine - 1)}…',
  ];
  var length = lines.fold(0, (sum, line) => sum + line.length + 1) - 1;
  if (length <= maxReportDiagnostics) return lines.join('\n');
  // The log is last, oldest line first: drop from just after its heading.
  final heading = lines.indexWhere((line) => line.startsWith('Log ('));
  final from = heading + 1;
  var drop = 0;
  while (length > maxReportDiagnostics && from + drop < lines.length) {
    length -= lines[from + drop].length + 1;
    drop++;
  }
  lines.removeRange(from, from + drop);
  final fitted = lines.join('\n');
  return fitted.length <= maxReportDiagnostics
      ? fitted
      : fitted.substring(0, maxReportDiagnostics);
}

/// Sends bug reports to the sync server (`POST /v1/reports`, no sign-in),
/// keeping the ones that can't go yet in a file.
class ReportSender {
  ReportSender({
    http.Client Function()? client,
    Future<Directory> Function()? directory,
    @visibleForTesting Uri? endpoint,
  }) : _client = client ?? http.Client.new,
       _directory = directory ?? getApplicationSupportDirectory,
       _endpoint =
           endpoint ??
           (SyncConfig.enabled ? SyncConfig.api('/v1/reports') : null);

  static const fileName = 'pending_reports.json';

  final http.Client Function() _client;
  final Future<Directory> Function() _directory;
  final Uri? _endpoint;

  /// Whether this build can send reports at all.
  static bool get available => SyncConfig.enabled;

  /// Whether this sender has a server to send to.
  bool get canSend => _endpoint != null;

  /// Whether the server takes reports now (`GET /v1/reports`): null when
  /// it can't tell (offline, or a server from before the question).
  Future<bool?> status() async {
    final endpoint = _endpoint;
    if (endpoint == null) return null;
    final client = _client();
    try {
      final response = await client
          .get(endpoint)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;
      final available = (jsonDecode(response.body) as Map)['available'];
      return available is bool ? available : null;
    } on Object catch (e) {
      debugPrint('Report status unknown: $e');
      return null;
    } finally {
      client.close();
    }
  }

  Future<ReportResult> send(Map<String, Object?> report) async {
    final result = await _post(report);
    if (result == ReportResult.queued) {
      await _save([...await _pending(), report]);
    }
    return result;
  }

  /// Sends the queued reports; keeps the ones that still can't go. Returns
  /// how many were sent.
  Future<int> flush() async {
    final pending = await _pending();
    if (pending.isEmpty) return 0;
    final left = <Map<String, Object?>>[];
    var sent = 0;
    for (final report in pending) {
      switch (await _post(report)) {
        case ReportResult.sent:
          sent++;
        case ReportResult.queued:
          left.add(report);
        case ReportResult.off || ReportResult.tooMany || ReportResult.refused:
          break; // Dropped: sending it again wouldn't help.
      }
    }
    await _save(left);
    return sent;
  }

  Future<ReportResult> _post(Map<String, Object?> report) async {
    final endpoint = _endpoint;
    if (endpoint == null) return ReportResult.refused;
    final client = _client();
    try {
      final response = await client
          .post(
            endpoint,
            headers: {'content-type': 'application/json'},
            body: jsonEncode(fitReport(report)),
          )
          .timeout(const Duration(seconds: 20));
      return switch (response.statusCode) {
        201 => ReportResult.sent,
        // Sending it again won't help: too many today, or not a report.
        429 => ReportResult.tooMany,
        400 || 413 => ReportResult.refused,
        // Reports are off on this server.
        503 when response.body.contains('reports_unavailable') =>
          ReportResult.off,
        // GitHub or the server is down: later.
        _ => ReportResult.queued,
      };
    } on Object catch (e) {
      debugPrint('Report not sent yet: $e');
      return ReportResult.queued;
    } finally {
      client.close();
    }
  }

  Future<File> _file() async => File('${(await _directory()).path}/$fileName');

  Future<List<Map<String, Object?>>> _pending() async {
    try {
      final file = await _file();
      if (!await file.exists()) return [];
      return (jsonDecode(await file.readAsString()) as List<Object?>)
          .cast<Map<String, Object?>>();
    } on Object {
      return [];
    }
  }

  Future<void> _save(List<Map<String, Object?>> reports) async {
    final file = await _file();
    if (reports.isEmpty) {
      if (await file.exists()) await file.delete();
      return;
    }
    // At most a few: older ones go first.
    final kept = reports.length > 5
        ? reports.sublist(reports.length - 5)
        : reports;
    await file.writeAsString(jsonEncode(kept));
  }
}
