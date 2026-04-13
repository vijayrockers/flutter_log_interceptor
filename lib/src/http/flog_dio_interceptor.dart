import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../flog.dart';
import '../flog_level.dart';
import '../flog_record.dart';

/// A [Dio] interceptor that logs every request, response, and error as
/// [FLogLevel.http] records.
///
/// Attach it once when configuring your [Dio] instance:
/// ```dart
/// final dio = Dio();
/// dio.interceptors.add(FLogDioInterceptor());
/// ```
///
/// All logging is suppressed in release mode (`kReleaseMode`).
class FLogDioInterceptor extends Interceptor {
  /// Creates an [FLogDioInterceptor].
  FLogDioInterceptor();

  /// Tag used for all log records produced by this interceptor.
  static const String _tag = 'Dio';

  // ── Stopwatch map to measure round-trip duration ─────────────────────
  final Map<int, DateTime> _startTimes = {};

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (!kReleaseMode) {
      _startTimes[options.hashCode] = DateTime.now();
      FLog.logHttp(FLogRecord(
        level: FLogLevel.http,
        tag: _tag,
        message: '${options.method} ${options.uri}',
        timestamp: DateTime.now(),
        httpMethod: options.method,
        httpUrl: options.uri.toString(),
      ));
    }
    handler.next(options);
  }

  @override
  void onResponse(
      Response<dynamic> response, ResponseInterceptorHandler handler) {
    if (!kReleaseMode) {
      final start = _startTimes.remove(response.requestOptions.hashCode);
      final durationMs = start != null
          ? DateTime.now().difference(start).inMilliseconds
          : null;
      final size = _formatSize(response);
      final bodyPreview = _bodyPreview(response.data);

      FLog.logHttp(FLogRecord(
        level: FLogLevel.http,
        tag: _tag,
        message:
            '${response.requestOptions.method} ${response.requestOptions.uri}',
        timestamp: DateTime.now(),
        httpMethod: response.requestOptions.method,
        httpUrl: response.requestOptions.uri.toString(),
        httpStatus: response.statusCode,
        httpDurationMs: durationMs,
        httpSize: size,
        httpBody: bodyPreview,
      ));
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (!kReleaseMode) {
      final start = _startTimes.remove(err.requestOptions.hashCode);
      final durationMs = start != null
          ? DateTime.now().difference(start).inMilliseconds
          : null;

      FLog.logHttp(FLogRecord(
        level: FLogLevel.http,
        tag: _tag,
        message: '${err.requestOptions.method} ${err.requestOptions.uri}',
        timestamp: DateTime.now(),
        httpMethod: err.requestOptions.method,
        httpUrl: err.requestOptions.uri.toString(),
        httpStatus: err.response?.statusCode,
        httpDurationMs: durationMs,
        httpBody: err.message,
        error: err,
        stackTrace: err.stackTrace,
      ));
    }
    handler.next(err);
  }

  // ── Helpers ──────────────────────────────────────────────────────────

  String? _formatSize(Response<dynamic> response) {
    final contentLength = response.headers.value('content-length');
    if (contentLength != null) {
      final bytes = int.tryParse(contentLength);
      if (bytes != null) return _humanBytes(bytes);
    }
    final body = response.data?.toString() ?? '';
    return _humanBytes(body.length);
  }

  String _humanBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String? _bodyPreview(dynamic data) {
    if (data == null) return null;
    if (data is String) return data.isEmpty ? null : data;
    return data.toString();
  }
}
