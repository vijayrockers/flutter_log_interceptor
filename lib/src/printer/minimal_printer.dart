import '../flog_level.dart';
import '../flog_record.dart';
import '../flog_theme.dart';
import 'ansi_utils.dart' as ansi;
import 'flog_printer.dart';

/// Console printer for [FLogTheme.minimal].
///
/// Produces plain coloured text with no badge backgrounds or section
/// dividers, e.g.:
/// ```
///   DEBUG  [AuthService] 10:32:01.204  Checking token validity
/// ```
class MinimalPrinter extends FLogPrinter {
  /// Creates a [MinimalPrinter] bound to [theme].
  const MinimalPrinter(super.theme);

  static const Map<FLogLevel, String> _labels = {
    FLogLevel.debug: 'DEBUG',
    FLogLevel.info: 'INFO ',
    FLogLevel.warn: 'WARN ',
    FLogLevel.error: 'ERROR',
    FLogLevel.fatal: 'FATAL',
    FLogLevel.http: 'HTTP ',
    FLogLevel.nav: 'NAV  ',
    FLogLevel.perf: 'PERF ',
  };

  @override
  List<String> format(FLogRecord record) {
    final idx = record.level.index;
    final labelRaw = _labels[record.level]!;
    final label = ansi.fg(ansi.badgeFg[idx], labelRaw);
    final tagPart =
        theme.showTag ? ansi.fg(ansi.tagFg[idx], '[${record.tag}]') : '';
    final tsPart = theme.showTimestamp
        ? ansi.fg(245, ansi.formatTimestamp(record.timestamp))
        : '';

    final lines = <String>[];

    if (record.level == FLogLevel.http) {
      lines.addAll(_formatHttp(record, label, tagPart, tsPart, idx));
    } else if (record.level == FLogLevel.nav) {
      lines.addAll(_formatNav(record, label, tagPart, tsPart, idx));
    } else if (record.level == FLogLevel.perf) {
      lines.addAll(_formatPerf(record, label, tagPart, tsPart));
    } else {
      lines.addAll(_formatStandard(record, label, tagPart, tsPart, idx));
    }

    return theme.boxedLogs ? wrapInBox(lines) : lines;
  }

  List<String> _formatStandard(
      FLogRecord r, String label, String tagPart, String tsPart, int idx) {
    final msgColor = ansi.msgFg[idx];
    final parts = <String>['  $label'];
    if (tagPart.isNotEmpty) parts.add(' $tagPart');
    if (tsPart.isNotEmpty) parts.add(' $tsPart');
    parts.add('  ${ansi.fg(msgColor, r.message)}');

    final lines = [parts.join('')];

    if (r.data != null && r.data!.isNotEmpty) {
      lines.add(ansi.coloriseJson(r.data!));
    }

    if (r.error != null) {
      lines.add('             ${ansi.fg(ansi.msgFg[idx], r.error.toString())}');
    }

    if (theme.showStackTrace && r.stackTrace != null) {
      lines.add('             ${ansi.fg(245, 'StackTrace:')}');
      for (final line in r.stackTrace.toString().split('\n').take(10)) {
        if (line.trim().isNotEmpty) {
          lines.add('               ${ansi.fg(245, line)}');
        }
      }
    }

    return lines;
  }

  List<String> _formatHttp(
      FLogRecord r, String label, String tagPart, String tsPart, int idx) {
    final msgColor = ansi.msgFg[idx];
    final method = r.httpMethod ?? '';
    final url = r.httpUrl ?? r.message;
    final firstLine = StringBuffer('  $label');
    if (tagPart.isNotEmpty) firstLine.write(' $tagPart');
    if (tsPart.isNotEmpty) firstLine.write(' $tsPart');
    firstLine.write('  ${ansi.fg(msgColor, method.padRight(7))} '
        '${ansi.fg(msgColor, url)}');

    final lines = [firstLine.toString()];

    if (r.httpStatus != null ||
        r.httpDurationMs != null ||
        r.httpSize != null) {
      final statusColor = _statusColor(r.httpStatus);
      final durationColor = _durationColor(r.httpDurationMs);
      final statusStr = r.httpStatus != null
          ? ansi.fg(statusColor,
              'Status: ${r.httpStatus} ${_statusText(r.httpStatus!)}')
          : '';
      final durationStr = r.httpDurationMs != null
          ? ansi.fg(durationColor, 'Duration: ${r.httpDurationMs}ms')
          : '';
      final sizeStr =
          r.httpSize != null ? ansi.fg(245, 'Size: ${r.httpSize}') : '';
      final detail = [statusStr, durationStr, sizeStr]
          .where((s) => s.isNotEmpty)
          .join(ansi.fg(245, '  ·  '));
      if (detail.isNotEmpty) lines.add('               $detail');
    }

    if (r.httpBody != null && r.httpBody!.isNotEmpty) {
      final truncated = r.httpBody!.length > theme.maxBodyLength
          ? '${r.httpBody!.substring(0, theme.maxBodyLength)}…'
          : r.httpBody!;
      lines.add(
          '               ${ansi.fg(245, 'Body:')} ${ansi.fg(msgColor, truncated)}');
    }

    return lines;
  }

  List<String> _formatNav(
      FLogRecord r, String label, String tagPart, String tsPart, int idx) {
    final parts = <String>['  $label'];
    if (tagPart.isNotEmpty) parts.add(' $tagPart');
    if (tsPart.isNotEmpty) parts.add(' $tsPart');
    parts.add('  ${ansi.fg(ansi.msgFg[idx], r.message)}');
    return [parts.join('')];
  }

  List<String> _formatPerf(
      FLogRecord r, String label, String tagPart, String tsPart) {
    final ms = int.tryParse(r.message.split(' ').last) ?? 0;
    final color = _perfColor(ms);
    final icon = theme.showIcons ? '' : '';
    final parts = <String>['  $label'];
    if (tagPart.isNotEmpty) parts.add(' $tagPart');
    if (tsPart.isNotEmpty) parts.add(' $tsPart');
    parts.add(
        '  ${ansi.fg(color, r.message)}  ${ansi.fg(color, '$icon${_perfLabel(ms)}')}');
    return [parts.join('')];
  }

  int _statusColor(int? status) {
    if (status == null) return 245;
    if (status >= 200 && status < 300) return 86;
    if (status >= 400) return 203;
    return 245;
  }

  int _durationColor(int? ms) {
    if (ms == null) return 245;
    if (ms < 300) return 86;
    if (ms < 1000) return 220;
    return 203;
  }

  String _statusText(int status) {
    const map = {
      200: 'OK',
      201: 'Created',
      204: 'No Content',
      301: 'Moved Permanently',
      302: 'Found',
      304: 'Not Modified',
      400: 'Bad Request',
      401: 'Unauthorized',
      403: 'Forbidden',
      404: 'Not Found',
      422: 'Unprocessable Entity',
      429: 'Too Many Requests',
      500: 'Internal Server Error',
      502: 'Bad Gateway',
      503: 'Service Unavailable',
    };
    return map[status] ?? '';
  }

  int _perfColor(int ms) {
    if (ms < 33) return 86;
    if (ms < 100) return 220;
    return 203;
  }

  String _perfLabel(int ms) {
    if (ms < 33) return 'smooth';
    if (ms < 100) return 'consider caching';
    return 'jank — target <16ms';
  }
}
