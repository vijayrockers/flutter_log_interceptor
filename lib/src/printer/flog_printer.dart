import 'ansi_utils.dart' as ansi;
import '../flog_record.dart';
import '../flog_theme.dart';

/// Abstract interface for converting an [FLogRecord] into one or more
/// printable strings.
///
/// Implement this class to create a completely custom output format and
/// pass an instance to [FLog.init] via a custom [FLogTheme].
///
/// Two built-in implementations are provided:
/// - [MinimalPrinter] — plain coloured text, used by [FLogTheme.minimal].
/// - [FuturisticPrinter] — badge backgrounds + section dividers, used by
///   [FLogTheme.futuristic].
abstract class FLogPrinter {
  /// The theme configuration this printer was constructed with.
  final FLogTheme theme;

  /// Creates an [FLogPrinter] bound to the given [theme].
  const FLogPrinter(this.theme);

  /// Formats [record] and returns the list of lines to print.
  ///
  /// Implementations must never return `null` or throw; return an empty
  /// list to suppress output for a particular record.
  List<String> format(FLogRecord record);

  // ── Box drawing ────────────────────────────────────────────────────

  static const int _boxWidth = 78;
  static const String _h = '─';
  static const String _tl = '┌';
  static const String _bl = '└';
  static const String _vl = '│';

  /// Wraps [lines] in a `┌─/│/└─` terminal box.
  ///
  /// Called by subclass `format()` implementations when
  /// [FLogTheme.boxedLogs] is `true`.
  List<String> wrapInBox(List<String> lines) {
    final border = ansi.fg(238, '$_tl${_h * _boxWidth}');
    final bottom = ansi.fg(238, '$_bl${_h * _boxWidth}');
    final bar = ansi.fg(238, _vl);
    return [
      border,
      for (final line in lines) '$bar $line',
      bottom,
    ];
  }
}
