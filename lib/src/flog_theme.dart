/// Visual configuration for [FLog] console output.
///
/// Use [FLogTheme.minimal] for clean, low-noise output or
/// [FLogTheme.futuristic] for full badge backgrounds, section dividers,
/// and performance icons.
///
/// To customise, pass named parameters to the default constructor and
/// only override the fields you care about:
///
/// ```dart
/// FLog.init(theme: FLogTheme(showTimestamp: false));
/// ```
class FLogTheme {
  /// Whether to render a coloured ANSI background behind the level badge.
  ///
  /// Enabled in [futuristic], disabled in [minimal].
  final bool showBadgeBackground;

  /// Whether to print `━━━` section headers and `───` dividers.
  ///
  /// Enabled in [futuristic], disabled in [minimal].
  final bool showSectionDividers;

  /// Whether to include the `HH:mm:ss.SSS` timestamp on each line.
  final bool showTimestamp;

  /// Whether to include the `[tag]` component on each line.
  final bool showTag;

  /// `strftime`-style format string for the timestamp column.
  ///
  /// Defaults to `'HH:mm:ss.SSS'`.
  final String timestampFormat;

  /// Whether to render ✓ / ⚡ / ✖ icons on PERF log lines.
  ///
  /// Enabled in [futuristic], disabled in [minimal].
  final bool showIcons;

  /// Whether to print the stack trace on `error` and `fatal` log lines.
  final bool showStackTrace;

  /// Maximum number of characters shown for HTTP response body previews.
  ///
  /// Defaults to `200`.
  final int maxBodyLength;

  /// When `true`, each log record is wrapped in a `┌─/│/└─` box in the
  /// terminal, making records visually distinct even without section dividers.
  ///
  /// Defaults to `false`.
  final bool boxedLogs;

  // ── Two built-in themes ─────────────────────────────────────────────

  /// Plain coloured text — no badge backgrounds, no dividers.
  ///
  /// Suitable for developers who prefer a clean, low-noise terminal.
  static const FLogTheme minimal = FLogTheme._minimal();

  /// Full badge backgrounds, `§N` section headers with `━━━/───` dividers,
  /// smart PERF icons, and `──►` nav arrows.
  ///
  /// Suitable for developers who want rich, scannable console output.
  static const FLogTheme futuristic = FLogTheme._futuristic();

  // ── Public constructor ──────────────────────────────────────────────

  /// Creates a custom [FLogTheme].
  ///
  /// Every field has a sensible default; only override what you need.
  const FLogTheme({
    this.showBadgeBackground = false,
    this.showSectionDividers = false,
    this.showTimestamp = true,
    this.showTag = true,
    this.timestampFormat = 'HH:mm:ss.SSS',
    this.showIcons = false,
    this.showStackTrace = true,
    this.maxBodyLength = 200,
    this.boxedLogs = false,
  });

  // ── Private named constructors for built-ins ────────────────────────

  const FLogTheme._minimal()
      : showBadgeBackground = false,
        showSectionDividers = false,
        showTimestamp = true,
        showTag = true,
        timestampFormat = 'HH:mm:ss.SSS',
        showIcons = false,
        showStackTrace = true,
        maxBodyLength = 200,
        boxedLogs = false;

  const FLogTheme._futuristic()
      : showBadgeBackground = true,
        showSectionDividers = true,
        showTimestamp = true,
        showTag = true,
        timestampFormat = 'HH:mm:ss.SSS',
        showIcons = true,
        showStackTrace = true,
        maxBodyLength = 200,
        boxedLogs = false;
}
