import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart';

import '../flog.dart';
import '../flog_level.dart';
import '../flog_record.dart';

/// A [BaseClient] wrapper that logs every request and response made via
/// `package:http` as [FLogLevel.http] records.
///
/// ```dart
/// final client = FLogHttpClient();
/// final response = await client.get(Uri.parse('https://api.example.com/data'));
/// ```
///
/// Optionally wrap an existing client:
/// ```dart
/// final client = FLogHttpClient(myCustomClient);
/// ```
///
/// All logging is suppressed in release mode (`kReleaseMode`).
class FLogHttpClient extends BaseClient {
  final Client _inner;

  /// Creates an [FLogHttpClient].
  ///
  /// If [inner] is omitted a default [Client] is created.
  FLogHttpClient([Client? inner]) : _inner = inner ?? Client();

  /// Tag used for all log records produced by this client.
  static const String _tag = 'http';

  @override
  Future<StreamedResponse> send(BaseRequest request) async {
    if (kReleaseMode) return _inner.send(request);

    final start = DateTime.now();

    FLog.logHttp(FLogRecord(
      level: FLogLevel.http,
      tag: _tag,
      message: '${request.method} ${request.url}',
      timestamp: start,
      httpMethod: request.method,
      httpUrl: request.url.toString(),
    ));

    final StreamedResponse response;
    try {
      response = await _inner.send(request);
    } catch (e, st) {
      FLog.logHttp(FLogRecord(
        level: FLogLevel.http,
        tag: _tag,
        message: '${request.method} ${request.url}',
        timestamp: DateTime.now(),
        httpMethod: request.method,
        httpUrl: request.url.toString(),
        httpDurationMs: DateTime.now().difference(start).inMilliseconds,
        error: e,
        stackTrace: st,
      ));
      rethrow;
    }

    final durationMs = DateTime.now().difference(start).inMilliseconds;
    final contentLength = response.contentLength;
    final size = contentLength != null ? _humanBytes(contentLength) : null;

    FLog.logHttp(FLogRecord(
      level: FLogLevel.http,
      tag: _tag,
      message: '${request.method} ${request.url}',
      timestamp: DateTime.now(),
      httpMethod: request.method,
      httpUrl: request.url.toString(),
      httpStatus: response.statusCode,
      httpDurationMs: durationMs,
      httpSize: size,
    ));

    return response;
  }

  @override
  void close() {
    _inner.close();
    super.close();
  }

  String _humanBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
