import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'flog.dart';
import 'flog_level.dart';
import 'flog_record.dart';

// ── Overlay theme ─────────────────────────────────────────────────────────────

class _OverlayTheme {
  final Color panelBg;
  final Color tileBg;
  final Color sectionBg;
  final Color chipBg;
  final Color handle;
  final Color divider;
  final Color primaryText;
  final Color secondaryText;
  final Color mutedText;
  final Color border;
  final bool isDark;

  const _OverlayTheme._({
    required this.panelBg,
    required this.tileBg,
    required this.sectionBg,
    required this.chipBg,
    required this.handle,
    required this.divider,
    required this.primaryText,
    required this.secondaryText,
    required this.mutedText,
    required this.border,
    required this.isDark,
  });

  factory _OverlayTheme.dark() => const _OverlayTheme._(
        panelBg: Color(0xFF1A1A2E),
        tileBg: Color(0xFF0F0F1E),
        sectionBg: Color(0xFF0A0A18),
        chipBg: Color(0xFF2A2A3E),
        handle: Colors.white24,
        divider: Colors.white12,
        primaryText: Colors.white,
        secondaryText: Colors.white70,
        mutedText: Colors.white38,
        border: Colors.white12,
        isDark: true,
      );

  factory _OverlayTheme.light() => const _OverlayTheme._(
        panelBg: Color(0xFFF5F5F5),
        tileBg: Color(0xFFFFFFFF),
        sectionBg: Color(0xFFEEEEEE),
        chipBg: Color(0xFFE0E0E0),
        handle: Colors.black26,
        divider: Colors.black12,
        primaryText: Colors.black87,
        secondaryText: Colors.black54,
        mutedText: Colors.black38,
        border: Colors.black12,
        isDark: false,
      );
}

/// The in-app log overlay widget.
///
/// Add it once near the root of your widget tree (e.g. inside a [Stack] in
/// [MaterialApp.builder]) and call [FLogOverlay.show] / [FLogOverlay.hide]
/// to toggle visibility.
///
/// It is **only rendered in debug mode** (`kDebugMode`). In release builds
/// the widget tree is empty.
///
/// Features:
/// - Scrollable list of log records with coloured badges.
/// - Level filter bar: ALL / DEBUG / INFO / WARN / ERROR / HTTP.
/// - Keyword search field.
/// - Expandable tiles for records with data, errors, or long messages.
/// - "Copy all" button — copies the full log history to the clipboard.
/// - "Clear" button — clears the in-memory history.
class FLogOverlay extends StatefulWidget {
  static final _key = GlobalKey<_FLogOverlayState>();

  /// Creates an [FLogOverlay].
  ///
  /// Only one instance should be in the widget tree at a time.
  FLogOverlay() : super(key: _key);

  /// Opens the overlay panel. No-op in release mode.
  static void show() => _key.currentState?.show();

  /// Closes the overlay panel.
  static void hide() => _key.currentState?.hide();

  @override
  State<FLogOverlay> createState() => _FLogOverlayState();
}

class _FLogOverlayState extends State<FLogOverlay> {
  OverlayEntry? _fabEntry;
  OverlayEntry? _panelEntry;
  bool _panelVisible = false;
  Offset _fabPosition = const Offset(-1, -1);

  static const MethodChannel _channel =
      MethodChannel('flutter_log_interceptor/shake');

  @override
  void initState() {
    super.initState();
    _listenForShake();
    // Insert the FAB into the real Navigator Overlay so it floats above
    // everything and has proper widget ancestors (Overlay, Directionality…).
    if (kDebugMode && FLog.showFloatingButton) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _fabEntry = OverlayEntry(builder: _buildFabEntry);
        Overlay.of(context).insert(_fabEntry!);
      });
    }
  }

  void _listenForShake() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onShake' && kDebugMode) show();
    });
  }

  /// Programmatically opens the overlay panel.
  void show() {
    if (!kDebugMode || _panelVisible) return;
    _panelVisible = true;
    _fabEntry?.markNeedsBuild(); // hide FAB while panel is open
    _panelEntry = OverlayEntry(builder: _buildPanelEntry);
    Overlay.of(context).insert(_panelEntry!);
  }

  /// Programmatically closes the overlay panel.
  void hide() {
    _panelVisible = false;
    _panelEntry?.remove();
    _panelEntry = null;
    _fabEntry?.markNeedsBuild(); // restore FAB
  }

  @override
  void dispose() {
    _fabEntry?.remove();
    _panelEntry?.remove();
    super.dispose();
  }

  /// This widget itself is invisible — all UI lives in OverlayEntries so that
  /// TextField (and other widgets needing an Overlay ancestor) work correctly.
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();

  // ── OverlayEntry builders ────────────────────────────────────────────

  Widget _buildFabEntry(BuildContext context) {
    if (_panelVisible) return const SizedBox.shrink();
    final screen = MediaQuery.of(context).size;
    final pos = _fabPosition.dx < 0
        ? Offset(screen.width - 72, screen.height - 160)
        : _fabPosition;
    return Positioned(
      left: pos.dx,
      top: pos.dy,
      child: IconTheme(
        data: const IconThemeData(color: Colors.white70),
        child: Material(
          color: Colors.transparent,
          child: GestureDetector(
            onPanUpdate: (d) {
              _fabPosition = Offset(
                (pos.dx + d.delta.dx).clamp(0, screen.width - 56),
                (pos.dy + d.delta.dy).clamp(0, screen.height - 56),
              );
              _fabEntry?.markNeedsBuild();
            },
            onTap: show,
            child: ValueListenableBuilder<int>(
              valueListenable: FLog.recordCount,
              builder: (_, count, __) => _FabButton(count: count),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPanelEntry(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: _FLogPanel(onClose: hide),
    );
  }
}

// ── Panel widget ──────────────────────────────────────────────────────────────

/// The bottom-sheet panel with the full log list, filter bar, and search field.
///
/// Extracted into its own [StatefulWidget] so it can manage its own state
/// (filter level, search query) independently of the overlay host, and so that
/// [TextField] has a proper [Overlay] ancestor via the [OverlayEntry] context.
class _FLogPanel extends StatefulWidget {
  final VoidCallback onClose;
  const _FLogPanel({required this.onClose});

  /// Persists the user's light/dark choice across panel open/close cycles.
  static bool _darkMode = true;

  @override
  State<_FLogPanel> createState() => _FLogPanelState();
}

class _FLogPanelState extends State<_FLogPanel> {
  FLogLevel? _filterLevel;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Rebuild the list whenever a new record is stored.
    FLog.recordCount.addListener(_onRecordsChanged);
  }

  void _onRecordsChanged() => setState(() {});

  @override
  void dispose() {
    FLog.recordCount.removeListener(_onRecordsChanged);
    _searchController.dispose();
    super.dispose();
  }

  List<FLogRecord> get _filtered {
    final query = _searchController.text.toLowerCase();
    return FLog.history.where((r) {
      if (_filterLevel != null && r.level != _filterLevel) return false;
      if (query.isEmpty) return true;
      return r.message.toLowerCase().contains(query) ||
          r.tag.toLowerCase().contains(query) ||
          (r.error?.toString().toLowerCase().contains(query) ?? false) ||
          (r.data?.toString().toLowerCase().contains(query) ?? false) ||
          (r.httpUrl?.toLowerCase().contains(query) ?? false) ||
          (r.httpBody?.toLowerCase().contains(query) ?? false) ||
          (r.httpMethod?.toLowerCase().contains(query) ?? false);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final t = _FLogPanel._darkMode ? _OverlayTheme.dark() : _OverlayTheme.light();
    return Stack(
      children: [
        // Scrim — tap outside the sheet to close.
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onClose,
          child: const SizedBox.expand(),
        ),
        // Sheet.
        Align(
          alignment: Alignment.bottomCenter,
          child: GestureDetector(
            onTap: () {}, // absorb taps so the scrim doesn't catch them
            child: Container(
              height: MediaQuery.of(context).size.height * 0.65,
              decoration: BoxDecoration(
                color: t.panelBg,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Column(
                children: [
                  _buildHandle(t),
                  _buildToolbar(context, t),
                  _buildFilterBar(t),
                  _buildSearchField(t),
                  Divider(color: t.divider, height: 1),
                  Expanded(child: _buildLogList(t)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHandle(_OverlayTheme t) => Container(
        margin: const EdgeInsets.only(top: 8, bottom: 4),
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: t.handle,
          borderRadius: BorderRadius.circular(2),
        ),
      );

  Widget _buildToolbar(BuildContext context, _OverlayTheme t) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Row(
          children: [
            Text(
              'FLog',
              style: TextStyle(
                color: t.primaryText,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(
                    ClipboardData(text: FLog.exportAsText()));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Logs copied to clipboard')),
                  );
                }
              },
              icon: Icon(Icons.copy, size: 16, color: t.secondaryText),
              label: Text('Copy all',
                  style: TextStyle(color: t.secondaryText, fontSize: 12)),
            ),
            TextButton.icon(
              onPressed: () {
                FLog.clearHistory();
                setState(() {});
              },
              icon: Icon(Icons.delete_outline, size: 16, color: t.secondaryText),
              label: Text('Clear',
                  style: TextStyle(color: t.secondaryText, fontSize: 12)),
            ),
            IconButton(
              icon: Icon(
                t.isDark ? Icons.light_mode : Icons.dark_mode,
                color: t.secondaryText,
                size: 20,
              ),
              onPressed: () =>
                  setState(() => _FLogPanel._darkMode = !_FLogPanel._darkMode),
            ),
            IconButton(
              icon: Icon(Icons.close, color: t.secondaryText, size: 20),
              onPressed: widget.onClose,
            ),
          ],
        ),
      );

  Widget _buildFilterBar(_OverlayTheme t) {
    const levels = <FLogLevel?>[
      null,
      FLogLevel.debug,
      FLogLevel.info,
      FLogLevel.warn,
      FLogLevel.error,
      FLogLevel.http,
    ];
    const labels = ['ALL', 'DEBUG', 'INFO', 'WARN', 'ERROR', 'HTTP'];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: List.generate(levels.length, (i) {
          final selected = _filterLevel == levels[i];
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: FilterChip(
              label: Text(labels[i],
                  style: TextStyle(
                    fontSize: 11,
                    color: selected ? Colors.black : t.secondaryText,
                  )),
              selected: selected,
              onSelected: (_) => setState(() => _filterLevel = levels[i]),
              backgroundColor: t.chipBg,
              selectedColor: _levelChipColor(levels[i]),
              checkmarkColor: Colors.black,
              padding: EdgeInsets.zero,
            ),
          );
        }),
      ),
    );
  }

  Widget _buildSearchField(_OverlayTheme t) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: TextField(
          controller: _searchController,
          style: TextStyle(color: t.primaryText, fontSize: 13),
          decoration: InputDecoration(
            hintText: 'Search logs…',
            hintStyle: TextStyle(color: t.mutedText),
            prefixIcon: Icon(Icons.search, color: t.mutedText, size: 18),
            border: OutlineInputBorder(
                borderSide: BorderSide(color: t.border)),
            enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: t.border)),
            focusedBorder: const OutlineInputBorder(
                borderSide: BorderSide(color: Colors.blueAccent)),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 8),
          ),
          onChanged: (_) => setState(() {}),
        ),
      );

  Widget _buildLogList(_OverlayTheme t) {
    final records = _filtered;
    final query = _searchController.text;
    if (records.isEmpty) {
      return Center(
        child: Text(
          query.isEmpty ? 'No logs' : 'No results for "$query"',
          style: TextStyle(color: t.mutedText),
        ),
      );
    }
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemCount: records.length,
      itemBuilder: (_, i) =>
          _LogTile(record: records[records.length - 1 - i], theme: t),
    );
  }

  Color _levelChipColor(FLogLevel? level) {
    switch (level) {
      case FLogLevel.debug:
        return Colors.blue.shade300;
      case FLogLevel.info:
        return Colors.green.shade300;
      case FLogLevel.warn:
        return Colors.amber.shade300;
      case FLogLevel.error:
        return Colors.red.shade300;
      case FLogLevel.http:
        return Colors.purple.shade300;
      default:
        return Colors.grey.shade400;
    }
  }
}

/// A single row in the log list.
///
/// Expandable when the record carries extra detail — a stacktrace, structured
/// data map, HTTP response info, or a long error message.  Tap the chevron (or
/// anywhere on the tile) to reveal the full content in a monospace block.
class _LogTile extends StatefulWidget {
  final FLogRecord record;
  final _OverlayTheme theme;

  const _LogTile({required this.record, required this.theme});

  @override
  State<_LogTile> createState() => _LogTileState();
}

class _LogTileState extends State<_LogTile> {
  bool _expanded = false;

  // ── helpers ─────────────────────────────────────────────────────────

  FLogRecord get r => widget.record;
  _OverlayTheme get t => widget.theme;

  bool get _hasExpandable =>
      r.stackTrace != null ||
      (r.data != null && r.data!.isNotEmpty) ||
      r.error != null ||
      r.httpBody != null ||
      (r.httpStatus != null ||
          r.httpDurationMs != null ||
          r.httpSize != null) ||
      r.message.length > 120;

  String _ts(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    final ms = dt.millisecond.toString().padLeft(3, '0');
    return '$h:$m:$s.$ms';
  }

  Color _msgColor(FLogLevel level) {
    if (t.isDark) {
      switch (level) {
        case FLogLevel.debug:
          return const Color(0xFFAFD7FF);
        case FLogLevel.info:
          return const Color(0xFFAFFFD7);
        case FLogLevel.warn:
          return const Color(0xFFFFD7AF);
        case FLogLevel.error:
          return const Color(0xFFFFAFAF);
        case FLogLevel.fatal:
          return const Color(0xFFFF8080);
        case FLogLevel.http:
          return const Color(0xFFD7AFFF);
        case FLogLevel.nav:
          return const Color(0xFFAFFFD7);
        case FLogLevel.perf:
          return const Color(0xFFFFD7AF);
      }
    } else {
      switch (level) {
        case FLogLevel.debug:
          return const Color(0xFF1565C0); // dark blue
        case FLogLevel.info:
          return const Color(0xFF2E7D32); // dark green
        case FLogLevel.warn:
          return const Color(0xFFE65100); // dark orange
        case FLogLevel.error:
          return const Color(0xFFC62828); // dark red
        case FLogLevel.fatal:
          return const Color(0xFF7B0000); // very dark red
        case FLogLevel.http:
          return const Color(0xFF6A1B9A); // dark purple
        case FLogLevel.nav:
          return const Color(0xFF2E7D32); // dark green
        case FLogLevel.perf:
          return const Color(0xFFE65100); // dark orange
      }
    }
  }

  // ── build ────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (!_hasExpandable) return _buildSimpleTile();
    return _buildExpandableTile();
  }

  /// Flat tile for records with nothing extra to show.
  Widget _buildSimpleTile() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: _tileHeader(isExpanded: false),
    );
  }

  /// Manually expandable tile for records that have extra detail.
  Widget _buildExpandableTile() {
    final accentColor = _msgColor(r.level);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _expanded = !_expanded),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: t.tileBg,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: t.border),
          // Coloured left accent so it's obvious this tile is special.
          gradient: LinearGradient(
            colors: [accentColor.withAlpha(25), Colors.transparent],
            stops: const [0.0, 0.15],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Header row ──────────────────────────────────────────────
            Padding(
              padding:
                  const EdgeInsets.only(left: 8, right: 4, top: 6, bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _tileHeader(isExpanded: _expanded)),
                  const SizedBox(width: 4),
                  // Expand/collapse button — clearly visible.
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: accentColor.withAlpha(30),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: accentColor.withAlpha(60)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _expanded ? 'LESS' : 'MORE',
                          style: TextStyle(
                            color: accentColor,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          _expanded
                              ? Icons.keyboard_arrow_up
                              : Icons.keyboard_arrow_down,
                          color: accentColor,
                          size: 12,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
            ),
            // ── Expanded body ────────────────────────────────────────────
            if (_expanded)
              Padding(
                padding: const EdgeInsets.only(left: 8, right: 8, bottom: 8),
                child: _buildExpandedBody(),
              ),
          ],
        ),
      ),
    );
  }

  /// The always-visible header row: badge · tag · timestamp · message.
  Widget _tileHeader({required bool isExpanded}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Badge(level: r.level),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                text: TextSpan(children: [
                  TextSpan(
                    text: '[${r.tag}] ',
                    style: TextStyle(color: t.secondaryText, fontSize: 11),
                  ),
                  TextSpan(
                    text: _ts(r.timestamp),
                    style: TextStyle(color: t.mutedText, fontSize: 11),
                  ),
                ]),
              ),
              Text(
                // Show at most 2 lines in the collapsed header; full text
                // appears in the expanded body.
                r.message,
                maxLines: _hasExpandable ? 2 : null,
                overflow:
                    _hasExpandable ? TextOverflow.ellipsis : TextOverflow.clip,
                style: TextStyle(color: _msgColor(r.level), fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// The expanded content block rendered below the header.
  Widget _buildExpandedBody() {
    final sections = <Widget>[];

    // Full message (only if it was truncated in the header).
    if (r.message.length > 120) {
      sections.add(_section(
        label: 'MESSAGE',
        color: _msgColor(r.level),
        content: r.message,
        theme: t,
      ));
    }

    // Error object.
    if (r.error != null) {
      sections.add(_section(
        label: 'ERROR',
        color: t.isDark ? const Color(0xFFFF8080) : const Color(0xFFC62828),
        content: r.error.toString(),
        theme: t,
      ));
    }

    // Stack trace.
    if (r.stackTrace != null) {
      sections.add(_section(
        label: 'STACK TRACE',
        color: t.secondaryText,
        content: r.stackTrace.toString().trimRight(),
        theme: t,
      ));
    }

    // Structured data.
    if (r.data != null && r.data!.isNotEmpty) {
      sections.add(_section(
        label: 'DATA',
        color: t.isDark ? const Color(0xFFD7AFD7) : const Color(0xFF6A1B9A),
        content: _prettyJson(r.data!),
        theme: t,
      ));
    }

    // HTTP details.
    if (r.level == FLogLevel.http) {
      final buf = StringBuffer();
      if (r.httpMethod != null) buf.writeln('Method : ${r.httpMethod}');
      if (r.httpUrl != null) buf.writeln('URL    : ${r.httpUrl}');
      if (r.httpStatus != null) buf.writeln('Status : ${r.httpStatus}');
      if (r.httpDurationMs != null) {
        buf.writeln('Time   : ${r.httpDurationMs} ms');
      }
      if (r.httpSize != null) buf.writeln('Size   : ${r.httpSize}');
      if (r.httpBody != null && r.httpBody!.isNotEmpty) {
        buf.writeln('Body:');
        buf.write(r.httpBody);
      }
      final detail = buf.toString().trimRight();
      if (detail.isNotEmpty) {
        sections.add(_section(
          label: 'HTTP',
          color: t.isDark ? const Color(0xFFD7AFFF) : const Color(0xFF6A1B9A),
          content: detail,
          theme: t,
        ));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: sections,
    );
  }

  /// A labelled monospace content block inside the expanded area.
  Widget _section({
    required String label,
    required Color color,
    required String content,
    required _OverlayTheme theme,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Label row.
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: color.withAlpha(40),
                borderRadius: BorderRadius.circular(3),
                border: Border.all(color: color.withAlpha(80)),
              ),
              child: Text(label,
                  style: TextStyle(
                      color: color,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8)),
            ),
            Expanded(
                child: Divider(color: theme.divider, height: 12, indent: 6)),
          ]),
          const SizedBox(height: 4),
          // Scrollable monospace content.
          Container(
            constraints: const BoxConstraints(maxHeight: 260),
            decoration: BoxDecoration(
              color: theme.sectionBg,
              borderRadius: BorderRadius.circular(4),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(8),
              child: SelectableText(
                content,
                style: TextStyle(
                  color: color.withAlpha(220),
                  fontSize: 11,
                  fontFamily: 'monospace',
                  height: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Converts a [Map] to an indented JSON-like string without any dependencies.
  String _prettyJson(Map<String, dynamic> map, {int indent = 0}) {
    final pad = '  ' * indent;
    final innerPad = '  ' * (indent + 1);
    final buf = StringBuffer()..writeln('{');
    final entries = map.entries.toList();
    for (var i = 0; i < entries.length; i++) {
      final k = entries[i].key;
      final v = entries[i].value;
      final comma = i < entries.length - 1 ? ',' : '';
      buf.writeln('$innerPad"$k": ${_encodeValue(v, indent + 1)}$comma');
    }
    buf.write('$pad}');
    return buf.toString();
  }

  String _encodeValue(dynamic v, int depth) {
    if (v == null) return 'null';
    if (v is bool) return v.toString();
    if (v is num) return v.toString();
    if (v is String) return '"$v"';
    if (v is Map<String, dynamic>) return _prettyJson(v, indent: depth);
    if (v is List) {
      if (v.isEmpty) return '[]';
      final pad = '  ' * depth;
      final innerPad = '  ' * (depth + 1);
      final items =
          v.map((e) => '$innerPad${_encodeValue(e, depth + 1)}').join(',\n');
      return '[\n$items\n$pad]';
    }
    return '"${v.toString()}"';
  }
}

/// Floating action button that opens the log overlay.
///
/// Shows a badge with the current record count. Drag to reposition.
class _FabButton extends StatelessWidget {
  final int count;

  const _FabButton({required this.count});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Main button.
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A2E),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white12),
            boxShadow: const [
              BoxShadow(
                color: Colors.black45,
                blurRadius: 8,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(
            Icons.list_alt_rounded,
            color: Colors.white70,
            size: 22,
          ),
        ),
        // Record count badge.
        if (count > 0)
          Positioned(
            top: -4,
            right: -4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: const Color(0xFF5F00AF),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF1A1A2E), width: 1.5),
              ),
              child: Text(
                count > 99 ? '99+' : '$count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Coloured level badge shown in the overlay list.
class _Badge extends StatelessWidget {
  final FLogLevel level;

  const _Badge({required this.level});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        decoration: BoxDecoration(
          color: _bg(level),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text(
          _label(level),
          style: TextStyle(
            color: _fg(level),
            fontSize: 9,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      );

  String _label(FLogLevel l) {
    switch (l) {
      case FLogLevel.debug:
        return 'DBG';
      case FLogLevel.info:
        return 'INF';
      case FLogLevel.warn:
        return 'WRN';
      case FLogLevel.error:
        return 'ERR';
      case FLogLevel.fatal:
        return 'FTL';
      case FLogLevel.http:
        return 'HTTP';
      case FLogLevel.nav:
        return 'NAV';
      case FLogLevel.perf:
        return 'PRF';
    }
  }

  Color _bg(FLogLevel l) {
    switch (l) {
      case FLogLevel.debug:
        return const Color(0xFF00005F);
      case FLogLevel.info:
        return const Color(0xFF005F00);
      case FLogLevel.warn:
        return const Color(0xFF5F5F00);
      case FLogLevel.error:
        return const Color(0xFF5F0000);
      case FLogLevel.fatal:
        return const Color(0xFF870000);
      case FLogLevel.http:
        return const Color(0xFF5F005F);
      case FLogLevel.nav:
        return const Color(0xFF005F5F);
      case FLogLevel.perf:
        return const Color(0xFF5F5F00);
    }
  }

  Color _fg(FLogLevel l) {
    switch (l) {
      case FLogLevel.debug:
        return const Color(0xFF5FAFFF);
      case FLogLevel.info:
        return const Color(0xFF5FFF87);
      case FLogLevel.warn:
        return const Color(0xFFFFD700);
      case FLogLevel.error:
        return const Color(0xFFFF5F5F);
      case FLogLevel.fatal:
        return const Color(0xFFFF0000);
      case FLogLevel.http:
        return const Color(0xFFD7AFD7);
      case FLogLevel.nav:
        return const Color(0xFF87FFD7);
      case FLogLevel.perf:
        return const Color(0xFFFF8700);
    }
  }
}
