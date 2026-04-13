/// Log level for [FLogRecord].
///
/// Each level maps to a distinct color and visual style in the console output.
enum FLogLevel {
  /// Blue — development/verbose information.
  debug,

  /// Green — general application events.
  info,

  /// Amber — things worth watching; non-fatal anomalies.
  warn,

  /// Red — failures, exceptions, and errors with optional stacktrace.
  error,

  /// Dark red — unhandled / crash-level failures.
  fatal,

  /// Purple — network requests and responses.
  http,

  /// Teal — route navigation changes (auto-logged when enabled).
  nav,

  /// Orange — frame render timing (auto-logged when enabled).
  perf,
}
