import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/local_date.dart';
import '../../domain/recording_match.dart';

/// Something Panopto refused or that couldn't reach it.
class PanoptoException implements Exception {
  const PanoptoException(this.code, [this.detail = '']);

  /// `reconnect`: the sign-in expired or was revoked (connect again).
  /// `client`: Panopto refused the Client ID or secret.
  /// `forbidden`, `not_found`, `http_<status>`, `network`, `bad_answer`.
  final String code;
  final String detail;

  bool get needsReconnect => code == 'reconnect';

  /// Likely gone on the next try: no connection, or Panopto had a problem.
  bool get isPassing =>
      code == 'network' || code == 'bad_answer' || code.startsWith('http_5');

  @override
  String toString() =>
      'PanoptoException($code${detail.isEmpty ? '' : ': $detail'})';
}

/// Read-only calls to Panopto's REST API (`/Panopto/api/v1`). LecCheck
/// never changes anything in Panopto.
class PanoptoApi {
  PanoptoApi({
    required this.site,
    required http.Client client,
    required this._token,
    this.networkRetry = const Duration(seconds: 3),
  }) : _http = client;

  /// The wait before reading again after a network error (once per call):
  /// a phone that just woke up often has no connection for a moment.
  final Duration networkRetry;

  /// The Panopto host, e.g. `huji.cloud.panopto.eu`.
  final String site;
  final http.Client _http;
  final Future<String> Function({bool refresh}) _token;

  /// Panopto lists 50 per page (HUJI, 2026-11-16): a page with fewer is
  /// the last one, and reading stops at an empty page anyway.
  static const pageSize = 50;
  static const maxPages = 20;

  /// Requests sent so far (each try counts), for Matching details.
  int requests = 0;

  /// Folders whose name matches [query] (a course number finds the course's
  /// folder at HUJI: `2026-27 -> 80430_1-מבוא להסתברות…`).
  Future<List<PanoptoFolderRef>> searchFolders(String query) async {
    final found = <PanoptoFolderRef>[];
    for (var page = 0; page < 5; page++) {
      final results = await _results('folders/search', {
        'searchQuery': query,
        'pageNumber': '$page',
      });
      if (results.isEmpty) break;
      for (final f in results) {
        final folder = _folderFromJson(f);
        if (folder != null) found.add(folder);
      }
      if (results.length < pageSize) break;
    }
    return found;
  }

  /// The folders directly inside folder [id].
  Future<List<PanoptoFolderRef>> childFolders(String id) async {
    final found = <PanoptoFolderRef>[];
    for (var page = 0; page < maxPages; page++) {
      final results = await _results('folders/$id/children', {
        'sortField': 'Name',
        'sortOrder': 'Asc',
        'pageNumber': '$page',
      });
      if (results.isEmpty) break;
      for (final f in results) {
        final folder = _folderFromJson(f, parentId: id);
        if (folder != null) found.add(folder);
      }
      if (results.length < pageSize) break;
    }
    return found;
  }

  static PanoptoFolderRef? _folderFromJson(
    Map<String, Object?> json, {
    String? parentId,
  }) {
    final id = json['Id'];
    if (id is! String) return null;
    final parent = json['ParentFolder'];
    final parentOf = parent is Map ? parent['Id'] : null;
    return PanoptoFolderRef(
      id: id.toLowerCase(),
      name: cleanName(json['Name'] as String? ?? ''),
      parentId: parentOf is String ? parentOf.toLowerCase() : parentId,
    );
  }

  /// One folder, or null when it doesn't exist or isn't visible.
  Future<PanoptoFolderRef?> folder(String id) async {
    try {
      final json = await _get('folders/$id');
      if (json is! Map) return null;
      return _folderFromJson(json.cast());
    } on PanoptoException catch (e) {
      if (e.code == 'not_found' || e.code == 'forbidden') return null;
      rethrow;
    }
  }

  /// A folder's recordings, newest first, down to the ones that started
  /// before [since].
  Future<List<PanoptoRecording>> folderRecordings(
    String folderId, {
    LocalDate? since,
  }) => _recordings(folderId, since: since);

  /// A folder's recordings added since it was read: newest first, until a
  /// page holds one of the [known] ids and every id in [unfinished] (known
  /// recordings still being recorded or processed) has been seen again; or
  /// down to [since], as [folderRecordings]. Panopto lists by the time a
  /// recording was created, which is when it starts.
  Future<List<PanoptoRecording>> newRecordings(
    String folderId, {
    required Set<String> known,
    Set<String> unfinished = const {},
    LocalDate? since,
  }) {
    final waiting = {...unfinished};
    var sawKnown = false;
    return _recordings(
      folderId,
      since: since,
      enough: (page) {
        for (final r in page) {
          if (known.contains(r.id)) sawKnown = true;
          waiting.remove(r.id);
        }
        return sawKnown && waiting.isEmpty;
      },
    );
  }

  Future<List<PanoptoRecording>> _recordings(
    String folderId, {
    LocalDate? since,
    bool Function(List<PanoptoRecording> page)? enough,
  }) async {
    final recordings = <PanoptoRecording>[];
    for (var page = 0; page < maxPages; page++) {
      final results = await _results('folders/$folderId/sessions', {
        'sortField': 'CreatedDate',
        'sortOrder': 'Desc',
        'pageNumber': '$page',
      });
      if (results.isEmpty) break;
      var older = 0;
      final read = <PanoptoRecording>[];
      for (final json in results) {
        final r = recordingFromJson(json, site: site);
        if (r == null) continue;
        read.add(r);
        if (since != null && r.wallStart.date.isBefore(since)) {
          older++;
        } else {
          recordings.add(r);
        }
      }
      if (since != null && older == results.length) break;
      if (enough != null && enough(read)) break;
      if (results.length < pageSize) break;
    }
    return recordings;
  }

  Future<List<Map<String, Object?>>> _results(
    String path,
    Map<String, String> query,
  ) async {
    final json = await _get(path, query);
    final results = json is Map ? json['Results'] : null;
    if (results is! List) throw const PanoptoException('bad_answer');
    return [
      for (final r in results)
        if (r is Map) r.cast<String, Object?>(),
    ];
  }

  /// GETs [path], asking for a new access token once if Panopto says the
  /// current one isn't valid, and reading once more after a network error.
  Future<Object?> _get(String path, [Map<String, String>? query]) async {
    final url = Uri.https(site, '/Panopto/api/v1/$path', query);
    var refreshed = false;
    String? refused;
    var networkRetried = false;
    while (true) {
      final token = await _tokenFor(refused);
      refused = null;
      final http.Response response;
      requests++;
      try {
        response = await _http
            .get(
              url,
              headers: {
                'Authorization': 'Bearer $token',
                'Accept': 'application/json',
              },
            )
            .timeout(const Duration(seconds: 30));
      } on Exception catch (e) {
        if (networkRetried) throw PanoptoException('network', '$e');
        networkRetried = true;
        await Future<void>.delayed(networkRetry);
        continue;
      }
      switch (response.statusCode) {
        case 200:
          try {
            return jsonDecode(utf8.decode(response.bodyBytes));
          } on FormatException {
            throw const PanoptoException('bad_answer');
          }
        case 401 when !refreshed:
          refreshed = true;
          refused = token;
          continue;
        case 401:
          throw const PanoptoException('reconnect', 'API refused the token');
        case 403:
          throw const PanoptoException('forbidden');
        case 404:
          throw const PanoptoException('not_found');
        default:
          throw PanoptoException('http_${response.statusCode}');
      }
    }
  }

  /// The token to send: a new one when [refused] was refused. Requests
  /// running side by side share one refresh, and one refreshed meanwhile.
  Future<String> _tokenFor(String? refused) async {
    if (refused == null) return _latest = await _token();
    if (_latest != null && _latest != refused) return _latest!;
    final pending = _refreshing ??= _token(refresh: true)
        .whenComplete(() => _refreshing = null);
    return _latest = await pending;
  }

  String? _latest;
  Future<String>? _refreshing;

  /// A recording from the API, or null without an id or start time.
  static PanoptoRecording? recordingFromJson(
    Map<String, Object?> json, {
    required String site,
  }) {
    final id = json['Id'];
    final start = json['StartTime'];
    if (id is! String || start is! String) return null;
    final wall = wallClock(start);
    if (wall == null) return null;
    final urls = json['Urls'];
    final viewer = urls is Map ? urls['ViewerUrl'] : null;
    final folder = json['Folder'];
    return PanoptoRecording(
      id: id.toLowerCase(),
      name: json['Name'] as String? ?? '',
      description: json['Description'] as String? ?? '',
      wallStart: wall,
      utcStart: realTime(start),
      startText: start,
      durationSec: (json['Duration'] as num?)?.toDouble() ?? 0,
      complete: isComplete(json['Status']),
      viewerUrl: viewer is String && viewer.isNotEmpty
          ? viewer
          : 'https://$site/Panopto/Pages/Viewer.aspx?id=$id',
      folderId: folder is String ? folder.toLowerCase() : null,
    );
  }

  /// [r] as the API sends it, for [recordingFromJson] to read back (the
  /// recordings remembered on the device).
  static Map<String, Object?> recordingToJson(PanoptoRecording r) => {
    'Id': r.id,
    'Name': r.name,
    'Description': r.description,
    'StartTime': r.startText ?? _wallText(r.wallStart),
    'Duration': r.durationSec,
    'Status': r.complete ? 4 : 3,
    'Urls': {'ViewerUrl': r.viewerUrl},
    'Folder': ?r.folderId,
  };

  static String _wallText(RecordingTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.date}T${two(t.minute ~/ 60)}:${two(t.minute % 60)}:00';
  }

  /// Complete (4) or Archived (6), as a number or a name: the API documents
  /// names and sends numbers, the enum's index.
  static bool isComplete(Object? status) => switch (status) {
    4 || 6 || 'Complete' || 'Archived' => true,
    _ => false,
  };

  /// `StartTime`'s date and clock digits, whatever zone it claims.
  static RecordingTime? wallClock(String text) {
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})')
        .firstMatch(text.trim());
    if (m == null) return null;
    int at(int i) => int.parse(m.group(i)!);
    return (date: LocalDate(at(1), at(2), at(3)), minute: at(4) * 60 + at(5));
  }

  /// `StartTime` as the real moment it claims, in the device's time zone;
  /// null when it names no zone.
  static RecordingTime? realTime(String text) {
    final trimmed = text.trim();
    if (!RegExp(r'(Z|[+-]\d{2}:?\d{2})$').hasMatch(trimmed)) return null;
    final parsed = DateTime.tryParse(
      trimmed.replaceFirstMapped(RegExp(r'(\.\d{6})\d+'), (m) => m.group(1)!),
    );
    if (parsed == null) return null;
    final local = parsed.toLocal();
    return (
      date: LocalDate.fromDateTime(local),
      minute: local.hour * 60 + local.minute,
    );
  }

  /// A folder name as people should read it: HTML entities decoded and
  /// Moodle's language tags (`{mlang he}…{mlang}{mlang en}…{mlang}`)
  /// reduced to [language]'s text, or the first.
  static String cleanName(String raw, {String language = 'he'}) {
    var text = raw;
    final parts = RegExp(r'\{mlang\s+(\w+)\}(.*?)\{mlang\}')
        .allMatches(text)
        .toList();
    if (parts.isNotEmpty) {
      final chosen = parts.firstWhere(
        (m) => m.group(1) == language,
        orElse: () => parts.first,
      );
      text = text.replaceRange(
        parts.first.start,
        parts.last.end,
        chosen.group(2)!,
      );
    }
    return _unescape(text).trim();
  }

  static String _unescape(String text) => text
      .replaceAll('&gt;', '>')
      .replaceAll('&lt;', '<')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'")
      .replaceAll('&amp;', '&');
}
