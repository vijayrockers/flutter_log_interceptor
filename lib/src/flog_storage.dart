import 'dart:convert';

import 'flog_record.dart';

/// In-memory circular buffer that holds the most recent [maxSize] log records.
///
/// Storage is only active when [FLog] is initialised with
/// `persistLogs: true`. All reads return an unmodifiable list snapshot.
class FLogStorage {
  /// Maximum number of records to keep in memory.
  final int maxSize;

  final List<FLogRecord> _buffer = [];

  /// Creates an [FLogStorage] with the given [maxSize].
  FLogStorage({this.maxSize = 500});

  /// Adds [record] to the buffer, evicting the oldest entry when the buffer
  /// is at capacity.
  void add(FLogRecord record) {
    if (_buffer.length >= maxSize) {
      _buffer.removeAt(0);
    }
    _buffer.add(record);
  }

  /// Returns an unmodifiable snapshot of the current log history.
  List<FLogRecord> get records => List.unmodifiable(_buffer);

  /// Removes all stored records.
  void clear() => _buffer.clear();

  /// Exports all records as a JSON array string.
  String exportAsJson() {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(_buffer.map((r) => r.toJson()).toList());
  }

  /// Exports all records as a plain-text string, one record per block.
  String exportAsText() {
    final buf = StringBuffer();
    for (final r in _buffer) {
      buf.writeln('[${r.level.name.toUpperCase()}] ${r.tag} '
          '${r.timestamp.toIso8601String()}');
      buf.writeln('  ${r.message}');
      if (r.error != null) buf.writeln('  Error: ${r.error}');
      if (r.stackTrace != null) buf.writeln('  StackTrace:\n${r.stackTrace}');
      buf.writeln();
    }
    return buf.toString();
  }
}
