// Internal ANSI helpers — not part of the public API.

/// Wraps [text] with a 256-colour foreground escape using colour code [n].
String fg(int n, String text) => '\x1B[38;5;${n}m$text\x1B[0m';

/// Wraps [text] with a 256-colour background escape using colour code [n].
String bg(int n, String text) => '\x1B[48;5;${n}m$text\x1B[0m';

/// Wraps [text] with both a background ([bgN]) and foreground ([fgN]) colour.
String badge(int bgN, int fgN, String text) =>
    '\x1B[48;5;${bgN}m\x1B[38;5;${fgN}m$text\x1B[0m';

/// Resets all ANSI attributes.
const String reset = '\x1B[0m';

// ── Per-level colour tables (Section 10) ──────────────────────────────

/// Badge background colour code per level index.
const List<int> badgeBg = [17, 22, 58, 52, 88, 54, 23, 58];

/// Badge foreground colour code per level index.
const List<int> badgeFg = [75, 86, 220, 203, 196, 183, 121, 214];

/// Message foreground colour code per level index.
const List<int> msgFg = [153, 158, 222, 217, 210, 189, 157, 222];

/// Tag foreground colour code per level index.
const List<int> tagFg = [245, 245, 245, 245, 245, 183, 121, 214];

// ── JSON syntax highlight colour codes (Section 10) ───────────────────
const int jsonKey = 183;
const int jsonString = 114;
const int jsonNumber = 220;
const int jsonBoolean = 209;
const int jsonBrace = 242;

// ── Timestamp helpers ─────────────────────────────────────────────────

/// Formats a [DateTime] as `HH:mm:ss.SSS`.
String formatTimestamp(DateTime dt) {
  final h = dt.hour.toString().padLeft(2, '0');
  final m = dt.minute.toString().padLeft(2, '0');
  final s = dt.second.toString().padLeft(2, '0');
  final ms = dt.millisecond.toString().padLeft(3, '0');
  return '$h:$m:$s.$ms';
}

// ── JSON colouriser ───────────────────────────────────────────────────

/// Returns a colourised, indented representation of [map].
String coloriseJson(Map<String, dynamic> map, {int indent = 16}) {
  final lines = _encodeMap(map, 0);
  final pad = ' ' * indent;
  return lines.map((l) => '$pad$l').join('\n');
}

List<String> _encodeMap(Map<String, dynamic> map, int depth) {
  if (map.isEmpty) return [fg(jsonBrace, '{}')];
  final out = <String>[];
  final indent = '  ' * (depth + 1);
  final closingIndent = '  ' * depth;
  out.add(fg(jsonBrace, '{'));
  final entries = map.entries.toList();
  for (var i = 0; i < entries.length; i++) {
    final k = entries[i].key;
    final v = entries[i].value;
    final comma = i < entries.length - 1 ? fg(jsonBrace, ',') : '';
    final keyStr = fg(jsonKey, '"$k"');
    final valStr = _encodeValue(v, depth + 1);
    out.add('$indent$keyStr${fg(jsonBrace, ':  ')}$valStr$comma');
  }
  out.add(fg(jsonBrace, '$closingIndent}'));
  return out;
}

List<String> _encodeList(List<dynamic> list, int depth) {
  if (list.isEmpty) return [fg(jsonBrace, '[]')];
  final out = <String>[];
  final indent = '  ' * (depth + 1);
  final closingIndent = '  ' * depth;
  out.add(fg(jsonBrace, '['));
  for (var i = 0; i < list.length; i++) {
    final comma = i < list.length - 1 ? fg(jsonBrace, ',') : '';
    out.add('$indent${_encodeValue(list[i], depth + 1)}$comma');
  }
  out.add(fg(jsonBrace, '$closingIndent]'));
  return out;
}

String _encodeValue(dynamic v, int depth) {
  if (v == null) return fg(jsonBoolean, 'null');
  if (v is bool) return fg(jsonBoolean, v.toString());
  if (v is num) return fg(jsonNumber, v.toString());
  if (v is String) return fg(jsonString, '"$v"');
  if (v is Map<String, dynamic>) return _encodeMap(v, depth).join('\n');
  if (v is List<dynamic>) return _encodeList(v, depth).join('\n');
  return fg(jsonString, '"${v.toString()}"');
}
