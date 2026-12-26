import 'dart:convert';

/// Decodes JSON as people and chatbots write it. Strict JSON is read as it
/// is; otherwise the slips that have only one meaning are put right first:
///
/// - a quotation mark inside a text (`"name": "חדו"א 1"`), and curly or
///   single quotes around one;
/// - a comma before a closing bracket, and `//` or `/* */` comments;
/// - names without quotes, `True`, `None`, and numbers starting with 0
///   (course numbers), which stay as text;
/// - invisible direction marks between the parts.
///
/// Anything else throws [FormatException], with where it stopped.
Object? decodeLooseJson(String text) {
  try {
    return jsonDecode(text);
  } on FormatException {
    // Not strict JSON: put right below.
  }
  final repaired = _Repair(text).run();
  try {
    return jsonDecode(repaired);
  } on FormatException catch (e) {
    throw _stopped(repaired, e.offset ?? repaired.length);
  }
}

/// Says where reading stopped, with the text around it.
FormatException _stopped(String text, int at) {
  final from = (at - 25).clamp(0, text.length);
  final to = (at + 15).clamp(0, text.length);
  final around = text.substring(from, to).replaceAll(RegExp(r'\s+'), ' ');
  return FormatException('The JSON isn\'t valid near: ${around.trim()}');
}

final _space = RegExp(
  r'[\s\u00A0\u200B-\u200F\u202A-\u202E\u2060-\u2069\uFEFF]',
);
const _curly = '“”„‟″';
const _single = "'‘’‚";

/// What can follow the comma after a value in an object: the next name.
final _nextName = RegExp(
  '["$_curly$_single]?[A-Za-z_][A-Za-z0-9_]*["$_curly$_single]?\\s*:',
);
final _bare = RegExp(r'[^\s,:{}\[\]"/]+');
final _leadingZero = RegExp(r'^0\d+$');

class _Repair {
  _Repair(this.text);

  final String text;
  final _out = StringBuffer();
  final _open = <String>[];
  var _at = 0;

  bool get _inObject => _open.isNotEmpty && _open.last == '{';

  String run() {
    var name = false;
    while ((_at = _skip(_at)) < text.length) {
      final c = text[_at];
      if (c == '"' || _curly.contains(c) || _single.contains(c)) {
        _string(c, name: name);
        continue;
      }
      switch (c) {
        case '{' || '[':
          _open.add(c);
          name = c == '{';
        case '}' || ']':
          if (_open.isNotEmpty) _open.removeLast();
          name = false;
        case ':':
          name = false;
        case ',':
          final next = _skip(_at + 1);
          if (next >= text.length || '}],'.contains(text[next])) {
            _at++;
            continue;
          }
          name = _inObject;
        default:
          final word = _bare.matchAsPrefix(text, _at)?[0];
          if (word == null) throw _stopped(text, _at);
          _out.write(switch (word) {
            'True' => 'true',
            'False' => 'false',
            'None' || 'undefined' => 'null',
            _ when name || _leadingZero.hasMatch(word) => jsonEncode(word),
            _ => word,
          });
          _at += word.length;
          continue;
      }
      _out.write(c);
      _at++;
    }
    return _out.toString();
  }

  /// The next character that means something: past spaces, invisible marks
  /// and comments.
  int _skip(int i) {
    while (i < text.length) {
      if (_space.matchAsPrefix(text, i) != null) {
        i++;
      } else if (text.startsWith('//', i)) {
        final end = text.indexOf('\n', i);
        i = end < 0 ? text.length : end + 1;
      } else if (text.startsWith('/*', i)) {
        final end = text.indexOf('*/', i + 2);
        i = end < 0 ? text.length : end + 2;
      } else {
        break;
      }
    }
    return i;
  }

  void _string(String quote, {required bool name}) {
    final closers = quote == '"'
        ? '"'
        : _curly.contains(quote)
        ? '$_curly"'
        : _single;
    _out.write('"');
    for (var i = _at + 1; i < text.length; i++) {
      final c = text[i];
      if (c == r'\' && i + 1 < text.length) {
        final next = text[++i];
        _out.write(r'"\/bfnrtu'.contains(next) ? '\\$next' : next);
      } else if (closers.contains(c) && _closes(i, name: name)) {
        _out.write('"');
        _at = i + 1;
        return;
      } else if (c == '"') {
        _out.write(r'\"');
      } else {
        _out.write(c.codeUnitAt(0) < 0x20 ? ' ' : c);
      }
    }
    throw const FormatException('The JSON stops in the middle of a text.');
  }

  /// Whether the quotation mark at [i] ends its text, by what comes after
  /// it. One inside a text is followed by more of the text.
  bool _closes(int i, {required bool name}) {
    final next = _skip(i + 1);
    if (next >= text.length) return true;
    final c = text[next];
    if (name) return c == ':';
    if (c == '}' || c == ']') return true;
    if (c != ',') return false;
    if (!_inObject) return true;
    final after = _skip(next + 1);
    return after >= text.length ||
        text[after] == '}' ||
        _nextName.matchAsPrefix(text, after) != null;
  }
}
