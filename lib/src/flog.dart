import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'flog_level.dart';
import 'flog_record.dart';
import 'flog_storage.dart';
import 'flog_theme.dart';
import 'printer/futuristic_printer.dart';
import 'printer/flog_printer.dart';
import 'printer/minimal_printer.dart';

/// Controls when the in-app [FLogOverlay] is shown.
enum FLogTrigger {
  /// Shake the device to open the overlay.
  shake,

  /// The overlay is disabled entirely.
  none,
}

/// The central singleton for `flutter_log_interceptor`.
///
/// Initialise once in `main()`:
/// ```dart
/// void main() {
///   FLog.init();
///   runApp(MyApp());
/// }
/// ```
///
/// All log methods are **no-ops in release mode** (`kReleaseMode == true`).
class FLog {
  FLog._();

  // ── Internal state ───────────────────────────────────────────────────

  static FLogLevel _minLevel = FLogLevel.debug;
  static FLogPrinter _printer = const MinimalPrinter(FLogTheme.minimal);
  static bool _persistLogs = false;
  static FLogStorage _storage = FLogStorage();
  static bool _initialised = false;
  static bool _showFloatingButton = false;

  /// Whether the floating debug button is shown above the app.
  static bool get showFloatingButton => _showFloatingButton;

  /// Notifies listeners whenever a new record is stored.
  ///
  /// The overlay subscribes to this so the list refreshes automatically.
  static final ValueNotifier<int> recordCount = ValueNotifier(0);

  /// The [RouteObserver] to add to `MaterialApp.navigatorObservers` when
  /// `autoLogNavigation` is enabled.
  ///
  /// ```dart
  /// MaterialApp(navigatorObservers: [FLog.navigatorObserver])
  /// ```
  static final FLogNavigatorObserver navigatorObserver =
      FLogNavigatorObserver._();

  // ── Init ─────────────────────────────────────────────────────────────

  /// Initialises [FLog] with the given configuration.
  ///
  /// Must be called once before any logging. Calling it more than once
  /// re-initialises with the new settings.
  ///
  /// Parameters:
  /// - [minLevel] — records below this level are ignored. Defaults to
  ///   [FLogLevel.debug].
  /// - [theme] — visual theme for console output. Defaults to
  ///   [FLogTheme.minimal].
  /// - [autoLogNavigation] — when `true`, registers [navigatorObserver] and
  ///   logs every route change as [FLogLevel.nav]. You must also add
  ///   [FLog.navigatorObserver] to `MaterialApp.navigatorObservers`.
  /// - [autoLogPerformance] — when `true`, hooks
  ///   [SchedulerBinding.addTimingsCallback] and logs frame timings as
  ///   [FLogLevel.perf].
  /// - [autoLogErrors] — when `true`, hooks [FlutterError.onError] and logs
  ///   every Flutter framework error as [FLogLevel.error].
  /// - [persistLogs] — when `true`, keeps log records in memory so they can
  ///   be exported via [exportAsJson] / [exportAsText].
  /// - [maxStoredLogs] — maximum records held in memory. Ignored when
  ///   [persistLogs] is `false`.
  /// - [overlayTrigger] — controls the in-app overlay. Currently only
  ///   [FLogTrigger.shake] and [FLogTrigger.none] are supported.
  static void init({
    FLogLevel minLevel = FLogLevel.debug,
    FLogTheme theme = FLogTheme.minimal,
    bool autoLogNavigation = false,
    bool autoLogPerformance = false,
    bool autoLogErrors = true,
    bool persistLogs = false,
    int maxStoredLogs = 500,
    FLogTrigger overlayTrigger = FLogTrigger.shake,
    bool boxedLogs = false,
    bool showFloatingButton = false,
  }) {
    if (kReleaseMode) return;
    _showFloatingButton = showFloatingButton;

    // Apply boxedLogs override onto whatever theme was passed in.
    final resolvedTheme = boxedLogs
        ? FLogTheme(
            showBadgeBackground: theme.showBadgeBackground,
            showSectionDividers: theme.showSectionDividers,
            showTimestamp: theme.showTimestamp,
            showTag: theme.showTag,
            timestampFormat: theme.timestampFormat,
            showIcons: theme.showIcons,
            showStackTrace: theme.showStackTrace,
            maxBodyLength: theme.maxBodyLength,
            boxedLogs: true,
          )
        : theme;

    _minLevel = minLevel;
    _persistLogs = persistLogs;
    _storage = FLogStorage(maxSize: maxStoredLogs);
    _printer = resolvedTheme.showBadgeBackground
        ? FuturisticPrinter(resolvedTheme)
        : MinimalPrinter(resolvedTheme);
    _initialised = true;

    if (autoLogErrors) {
      final originalHandler = FlutterError.onError;
      FlutterError.onError = (FlutterErrorDetails details) {
        FLog.e(
          details.exceptionAsString(),
          tag: 'Flutter',
          error: details.exception,
          stackTrace: details.stack,
        );
        originalHandler?.call(details);
      };
    }

    if (autoLogPerformance) {
      SchedulerBinding.instance.addTimingsCallback((timings) {
        for (final timing in timings) {
          final ms = timing.totalSpan.inMilliseconds;
          _logPerf(durationMs: ms);
        }
      });
    }
  }

  // ── Core logger ──────────────────────────────────────────────────────

  static void _log(FLogRecord record) {
    if (kReleaseMode) return;
    if (!_initialised) return;
    if (record.level.index < _minLevel.index) return;

    if (_persistLogs) {
      _storage.add(record);
      // Defer the ValueNotifier update to avoid "Build scheduled during frame"
      // errors when logging is triggered inside a build/layout/paint callback.
      SchedulerBinding.instance.addPostFrameCallback(
        (_) => recordCount.value++,
      );
    }

    // Join all lines into a single developer.log call so multi-line records
    // (HTTP status+body, stacktraces, JSON data) are emitted atomically and
    // cannot be interleaved with concurrent log calls.
    final output = _printer.format(record).join('\n');
    if (output.isNotEmpty) {
      developer.log('$output\n',
          name: record.tag, level: _levelValue(record.level));
    }
  }

  // ── Public log methods ───────────────────────────────────────────────

  /// Logs a [FLogLevel.debug] message.
  static void d(
    String message, {
    String? tag,
    Map<String, dynamic>? data,
  }) {
    if (kReleaseMode) return;
    _log(FLogRecord(
      level: FLogLevel.debug,
      tag: tag ?? 'FLog',
      message: message,
      timestamp: DateTime.now(),
      data: data,
    ));
  }

  /// Logs a [FLogLevel.info] message.
  static void i(
    String message, {
    String? tag,
    Map<String, dynamic>? data,
  }) {
    if (kReleaseMode) return;
    _log(FLogRecord(
      level: FLogLevel.info,
      tag: tag ?? 'FLog',
      message: message,
      timestamp: DateTime.now(),
      data: data,
    ));
  }

  /// Logs a [FLogLevel.warn] message.
  static void w(
    String message, {
    String? tag,
    Map<String, dynamic>? data,
  }) {
    if (kReleaseMode) return;
    _log(FLogRecord(
      level: FLogLevel.warn,
      tag: tag ?? 'FLog',
      message: message,
      timestamp: DateTime.now(),
      data: data,
    ));
  }

  /// Logs a [FLogLevel.error] message with an optional [error] object and
  /// [stackTrace].
  static void e(
    String message, {
    String? tag,
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (kReleaseMode) return;
    _log(FLogRecord(
      level: FLogLevel.error,
      tag: tag ?? 'FLog',
      message: message,
      timestamp: DateTime.now(),
      error: error,
      stackTrace: stackTrace,
    ));
  }

  /// Logs a [FLogLevel.fatal] message with an optional [error] object and
  /// [stackTrace].
  static void f(
    String message, {
    String? tag,
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (kReleaseMode) return;
    _log(FLogRecord(
      level: FLogLevel.fatal,
      tag: tag ?? 'FLog',
      message: message,
      timestamp: DateTime.now(),
      error: error,
      stackTrace: stackTrace,
    ));
  }

  /// Logs an HTTP record directly. Used by [FLogDioInterceptor] and
  /// [FLogHttpClient].
  static void logHttp(FLogRecord record) {
    if (kReleaseMode) return;
    _log(record);
  }

  // ── Internal specialised loggers ─────────────────────────────────────

  static void _logNav({required String from, required String to}) {
    if (kReleaseMode) return;
    _log(FLogRecord(
      level: FLogLevel.nav,
      tag: 'Router',
      message: '$from  ──►  $to',
      timestamp: DateTime.now(),
    ));
  }

  static void _logPerf({required int durationMs, String widgetName = '?'}) {
    if (kReleaseMode) return;
    _log(FLogRecord(
      level: FLogLevel.perf,
      tag: 'Render',
      message: '${widgetName.padRight(20)} ${durationMs}ms',
      timestamp: DateTime.now(),
    ));
  }

  // ── History & Export ─────────────────────────────────────────────────

  /// Returns the current in-memory log history.
  ///
  /// Always returns an empty list when `persistLogs` was `false` at init.
  static List<FLogRecord> get history => _storage.records;

  /// Exports the log history as an indented JSON array string.
  static String exportAsJson() => _storage.exportAsJson();

  /// Exports the log history as a plain-text string.
  static String exportAsText() => _storage.exportAsText();

  /// Clears the in-memory log history.
  static void clearHistory() {
    _storage.clear();
    recordCount.value = 0;
  }

  // ── Helpers ──────────────────────────────────────────────────────────

  static int _levelValue(FLogLevel level) {
    switch (level) {
      case FLogLevel.debug:
        return 500;
      case FLogLevel.info:
        return 800;
      case FLogLevel.warn:
        return 900;
      case FLogLevel.error:
        return 1000;
      case FLogLevel.fatal:
        return 1200;
      case FLogLevel.http:
        return 700;
      case FLogLevel.nav:
        return 600;
      case FLogLevel.perf:
        return 650;
    }
  }
}

// ── Top-level shorthand functions ─────────────────────────────────────────

/// Shorthand for [FLog.d]. No-op in release mode.
void logD(String msg, {String? tag, Map<String, dynamic>? data}) =>
    FLog.d(msg, tag: tag, data: data);

/// Shorthand for [FLog.i]. No-op in release mode.
void logI(String msg, {String? tag, Map<String, dynamic>? data}) =>
    FLog.i(msg, tag: tag, data: data);

/// Shorthand for [FLog.w]. No-op in release mode.
void logW(String msg, {String? tag, Map<String, dynamic>? data}) =>
    FLog.w(msg, tag: tag, data: data);

/// Shorthand for [FLog.e]. No-op in release mode.
void logE(String msg, {String? tag, Object? error, StackTrace? st}) =>
    FLog.e(msg, tag: tag, error: error, stackTrace: st);

/// Shorthand for [FLog.f]. No-op in release mode.
void logF(String msg, {String? tag, Object? error, StackTrace? st}) =>
    FLog.f(msg, tag: tag, error: error, stackTrace: st);

// ── Navigator observer ────────────────────────────────────────────────────

/// A [NavigatorObserver] that logs every route push, pop, and replace as
/// [FLogLevel.nav].
///
/// Add to `MaterialApp.navigatorObservers`:
/// ```dart
/// MaterialApp(navigatorObservers: [FLog.navigatorObserver])
/// ```
class FLogNavigatorObserver extends NavigatorObserver {
  FLogNavigatorObserver._();

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    FLog._logNav(
      from: previousRoute?.settings.name ?? '/',
      to: route.settings.name ?? route.runtimeType.toString(),
    );
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    FLog._logNav(
      from: route.settings.name ?? route.runtimeType.toString(),
      to: previousRoute?.settings.name ?? '/',
    );
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    FLog._logNav(
      from: oldRoute?.settings.name ?? '?',
      to: newRoute?.settings.name ?? '?',
    );
  }
}

// ── GoRouter observer ─────────────────────────────────────────────────────────

/// A [NavigatorObserver] designed for use with **GoRouter**.
///
/// GoRouter populates [RouteSettings.name] with the full route path
/// (e.g. `/home`, `/profile/123`). This observer reads that path and logs
/// every navigation event at [FLogLevel.nav], skipping framework-internal
/// routes that don't start with `/`.
///
/// Pass it to GoRouter's `observers` parameter:
/// ```dart
/// GoRouter(
///   observers: [FLogGoRouterObserver()],
///   routes: [...],
/// )
/// ```
class FLogGoRouterObserver extends NavigatorObserver {
  /// Creates an [FLogGoRouterObserver].
  FLogGoRouterObserver();

  /// Returns the path from [route]'s settings if it looks like a GoRouter
  /// path (starts with `/`), otherwise falls back to `?`.
  String _path(Route<dynamic>? route) {
    final name = route?.settings.name;
    if (name != null && name.startsWith('/')) return name;
    return '?';
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    final to = _path(route);
    if (to == '?') return; // skip framework-internal routes
    FLog._logNav(from: _path(previousRoute), to: to);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    final from = _path(route);
    if (from == '?') return;
    FLog._logNav(from: from, to: _path(previousRoute));
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final to = _path(newRoute);
    if (to == '?') return;
    FLog._logNav(from: _path(oldRoute), to: to);
  }
}
