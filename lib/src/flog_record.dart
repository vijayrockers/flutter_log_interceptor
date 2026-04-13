import 'flog_level.dart';

/// An immutable log record produced by [FLog].
///
/// HTTP-specific fields ([httpMethod], [httpUrl], [httpStatus],
/// [httpDurationMs], [httpSize], [httpBody]) are only set when
/// [level] is [FLogLevel.http].
class FLogRecord {
  /// The severity level of this log entry.
  final FLogLevel level;

  /// The source tag — usually a class name or a manual string.
  final String tag;

  /// The human-readable log message.
  final String message;

  /// When this record was created.
  final DateTime timestamp;

  /// The error object attached to this record (optional).
  final Object? error;

  /// The stack trace attached to this record (optional).
  final StackTrace? stackTrace;

  /// Arbitrary structured data rendered as indented JSON (optional).
  final Map<String, dynamic>? data;

  // ── HTTP-only fields ──────────────────────────────────────────────────

  /// HTTP verb: GET, POST, PUT, DELETE, PATCH (only for [FLogLevel.http]).
  final String? httpMethod;

  /// Full request URL (only for [FLogLevel.http]).
  final String? httpUrl;

  /// HTTP response status code (only for [FLogLevel.http]).
  final int? httpStatus;

  /// Round-trip duration in milliseconds (only for [FLogLevel.http]).
  final int? httpDurationMs;

  /// Human-readable response size, e.g. "4.2 KB" (only for [FLogLevel.http]).
  final String? httpSize;

  /// Preview of the response body, truncated to [FLogTheme.maxBodyLength]
  /// (only for [FLogLevel.http]).
  final String? httpBody;

  /// Creates an [FLogRecord].
  const FLogRecord({
    required this.level,
    required this.tag,
    required this.message,
    required this.timestamp,
    this.error,
    this.stackTrace,
    this.data,
    this.httpMethod,
    this.httpUrl,
    this.httpStatus,
    this.httpDurationMs,
    this.httpSize,
    this.httpBody,
  });

  /// Converts this record to a JSON-serializable [Map].
  Map<String, dynamic> toJson() => {
        'level': level.name,
        'tag': tag,
        'message': message,
        'timestamp': timestamp.toIso8601String(),
        if (error != null) 'error': error.toString(),
        if (stackTrace != null) 'stackTrace': stackTrace.toString(),
        if (data != null) 'data': data,
        if (httpMethod != null) 'httpMethod': httpMethod,
        if (httpUrl != null) 'httpUrl': httpUrl,
        if (httpStatus != null) 'httpStatus': httpStatus,
        if (httpDurationMs != null) 'httpDurationMs': httpDurationMs,
        if (httpSize != null) 'httpSize': httpSize,
        if (httpBody != null) 'httpBody': httpBody,
      };
}
