# Roadmap

## v0.1.0 — Initial release ✅

- [x] `FLog.init()` with `kReleaseMode` guard
- [x] 8 log levels: debug, info, warn, error, fatal, http, nav, perf
- [x] `FLogTheme.minimal` and `FLogTheme.futuristic` with ANSI 256-colour output
- [x] `boxedLogs` — wrap each terminal record in `┌─/│/└─` box-drawing characters
- [x] Global shorthand functions: `logD / logI / logW / logE / logF`
- [x] `FLogMixin` — auto-tag logs with the enclosing class name
- [x] `FLogDioInterceptor` and `FLogHttpClient` for HTTP logging
- [x] `autoLogErrors` via `FlutterError.onError`
- [x] `autoLogNavigation` via `FLogNavigatorObserver`
- [x] `FLogGoRouterObserver` for GoRouter path-based navigation logging
- [x] `autoLogPerformance` via `SchedulerBinding`
- [x] In-memory log history with `exportAsJson()` / `exportAsText()`
- [x] `FLogOverlay` — in-app panel with level filter, keyword search, expandable tiles
- [x] `showFloatingButton` — draggable FAB with live record count badge
- [x] `FLog.recordCount` `ValueNotifier` for reactive UIs

## v0.2.0

- [ ] Shake-to-open overlay trigger (accelerometer)
- [ ] Log persistence across hot restarts (Hive / shared_preferences)
- [ ] Share sheet integration — share log file directly from the overlay

## v0.3.0

- [ ] VS Code extension — live log panel in the IDE sidebar
- [ ] WebSocket log streaming to browser devtools
