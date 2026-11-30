import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../domain/recording_match.dart';
import '../dev/dev_log.dart';
import 'panopto_api.dart';

/// What this device last read of one Panopto folder.
class CachedFolder {
  CachedFolder({
    this.name = '',
    this.fullAt,
    this.readAt,
    this.children,
    this.childrenAt,
    List<PanoptoRecording>? recordings,
  }) : recordings = recordings ?? [];

  factory CachedFolder.fromJson(Map<String, Object?> json) {
    DateTime? at(String key) => switch (json[key]) {
      final int ms => DateTime.fromMillisecondsSinceEpoch(ms),
      _ => null,
    };
    final children = json['children'];
    return CachedFolder(
      name: json['name'] as String? ?? '',
      fullAt: at('fullAt'),
      readAt: at('readAt'),
      childrenAt: at('childrenAt'),
      children: children is! List
          ? null
          : [
              for (final c in children)
                if (c is Map) PanoptoFolderRef.fromJson(c.cast()),
            ],
      recordings: [
        for (final r in json['recordings'] as List? ?? const [])
          if (r is Map)
            ?PanoptoApi.recordingFromJson(r.cast(), site: 'unknown'),
      ],
    );
  }

  String name;

  /// When its whole list was last read.
  DateTime? fullAt;

  /// When it was last read, whole or only what's new.
  DateTime? readAt;

  /// The folders inside it; null when never asked.
  List<PanoptoFolderRef>? children;
  DateTime? childrenAt;

  /// Its recordings since a week before the semester, newest first.
  List<PanoptoRecording> recordings;

  Map<String, Object?> toJson() => {
    'name': name,
    'fullAt': fullAt?.millisecondsSinceEpoch,
    'readAt': readAt?.millisecondsSinceEpoch,
    'childrenAt': childrenAt?.millisecondsSinceEpoch,
    'children': children == null
        ? null
        : [for (final c in children!) c.toJson()],
    'recordings': [for (final r in recordings) PanoptoApi.recordingToJson(r)],
  };
}

/// The Panopto folders and recordings this device has read, so a look can
/// ask only for what's new. Kept in one file on the device; nothing syncs.
/// It's only a copy of what Panopto has: a file that can't be read is
/// treated as empty, and the next look reads everything again.
class RecordingCache {
  /// [file] null: in memory only (tests, or no folder to keep it in).
  RecordingCache({this._file});

  /// The file in the app's support folder.
  factory RecordingCache.onDevice() => RecordingCache(
    file: () async {
      try {
        final dir = await getApplicationSupportDirectory();
        return File('${dir.path}/panopto_recordings.json');
      } on Object catch (e) {
        DevLog.add('Panopto: recordings kept in memory only ($e)');
        return null;
      }
    },
  );

  static const _version = 1;

  /// Folders not read for this long are forgotten.
  static const keep = Duration(days: 60);

  final Future<File?> Function()? _file;
  Map<String, CachedFolder>? _folders;

  /// The folders by id, read from the file the first time.
  Future<Map<String, CachedFolder>> folders() async =>
      _folders ??= await _load();

  Future<Map<String, CachedFolder>> _load() async {
    final file = await _file?.call();
    _onFile = file != null;
    if (file == null) return {};
    try {
      if (!file.existsSync()) return {};
      final json = jsonDecode(await file.readAsString());
      if (json is! Map || json['v'] != _version) return {};
      final folders = json['folders'];
      if (folders is! Map) return {};
      return {
        for (final MapEntry(:key, :value) in folders.entries)
          if (key is String && value is Map)
            key: CachedFolder.fromJson(value.cast()),
      };
    } on Object catch (e) {
      DevLog.add('Panopto: remembered recordings unreadable ($e)');
      return {};
    }
  }

  /// Reads the file again on the next [folders] (another isolate may have
  /// written it). Kept only in memory: nothing to read again.
  void reload() {
    if (_onFile) _folders = null;
  }

  bool _onFile = false;

  /// Writes the file, without the folders not read for [keep].
  Future<void> save(DateTime now) async {
    final folders = _folders;
    if (folders == null) return;
    folders.removeWhere(
      (_, f) => f.readAt != null && now.difference(f.readAt!) > keep,
    );
    final file = await _file?.call();
    if (file == null) return;
    try {
      // Written next to it, then moved over it: never half a file.
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(
        jsonEncode({
          'v': _version,
          'folders': {
            for (final MapEntry(:key, :value) in folders.entries)
              key: value.toJson(),
          },
        }),
        flush: true,
      );
      await tmp.rename(file.path);
    } on Object catch (e) {
      DevLog.add('Panopto: remembered recordings not saved ($e)');
    }
  }

  /// Forgets everything (Disconnect).
  Future<void> clear() async {
    _folders = {};
    final file = await _file?.call();
    try {
      if (file != null && file.existsSync()) await file.delete();
    } on Object catch (e) {
      DevLog.add('Panopto: remembered recordings not deleted ($e)');
    }
  }
}
