import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_log_interceptor/flutter_log_interceptor.dart';

void main() {
  // Required so SchedulerBinding.instance is available in unit tests.
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // Re-initialise with a clean state before every test.
    FLog.init(
      minLevel: FLogLevel.debug,
      theme: FLogTheme.minimal,
      autoLogErrors: false,
      persistLogs: true,
      maxStoredLogs: 100,
    );
    FLog.clearHistory();
  });

  // ── init ────────────────────────────────────────────────────────────

  group('FLog.init', () {
    test('sets up without throwing', () {
      expect(() => FLog.init(), returnsNormally);
    });

    test('re-initialisation clears previous state', () {
      FLog.d('before reinit');
      FLog.init(persistLogs: true);
      FLog.clearHistory();
      expect(FLog.history, isEmpty);
    });
  });

  // ── log level filtering ─────────────────────────────────────────────

  group('minLevel filtering', () {
    test('logs at or above minLevel are stored', () {
      FLog.init(
          minLevel: FLogLevel.warn, persistLogs: true, autoLogErrors: false);
      FLog.clearHistory();

      FLog.w('warn message');
      FLog.e('error message');

      expect(FLog.history.length, 2);
    });

    test('logs below minLevel are suppressed', () {
      FLog.init(
          minLevel: FLogLevel.warn, persistLogs: true, autoLogErrors: false);
      FLog.clearHistory();

      FLog.d('debug message');
      FLog.i('info message');

      expect(FLog.history, isEmpty);
    });
  });

  // ── log methods ─────────────────────────────────────────────────────

  group('FLog log methods', () {
    test('d() stores a debug record', () {
      FLog.d('hello debug', tag: 'Test');
      expect(FLog.history.length, 1);
      final r = FLog.history.first;
      expect(r.level, FLogLevel.debug);
      expect(r.tag, 'Test');
      expect(r.message, 'hello debug');
    });

    test('i() stores an info record', () {
      FLog.i('hello info', tag: 'Test');
      expect(FLog.history.first.level, FLogLevel.info);
    });

    test('w() stores a warn record', () {
      FLog.w('hello warn', tag: 'Test');
      expect(FLog.history.first.level, FLogLevel.warn);
    });

    test('e() stores an error record with error and stackTrace', () {
      final err = Exception('boom');
      final st = StackTrace.current;
      FLog.e('error msg', tag: 'Test', error: err, stackTrace: st);
      final r = FLog.history.first;
      expect(r.level, FLogLevel.error);
      expect(r.error, err);
      expect(r.stackTrace, st);
    });

    test('f() stores a fatal record', () {
      FLog.f('fatal msg', tag: 'Test');
      expect(FLog.history.first.level, FLogLevel.fatal);
    });
  });

  // ── global shorthand functions ──────────────────────────────────────

  group('global shorthand functions', () {
    test('logD stores a debug record', () {
      logD('shorthand debug', tag: 'Shorthand');
      expect(FLog.history.first.level, FLogLevel.debug);
    });

    test('logI stores an info record', () {
      logI('shorthand info');
      expect(FLog.history.first.level, FLogLevel.info);
    });

    test('logW stores a warn record', () {
      logW('shorthand warn');
      expect(FLog.history.first.level, FLogLevel.warn);
    });

    test('logE stores an error record', () {
      logE('shorthand error', error: Exception('x'));
      expect(FLog.history.first.level, FLogLevel.error);
    });

    test('logF stores a fatal record', () {
      logF('shorthand fatal');
      expect(FLog.history.first.level, FLogLevel.fatal);
    });
  });

  // ── structured data ─────────────────────────────────────────────────

  group('structured data', () {
    test('data map is stored on the record', () {
      FLog.i('order placed', data: {'orderId': 'ORD_1', 'amount': 999});
      final r = FLog.history.first;
      expect(r.data, {'orderId': 'ORD_1', 'amount': 999});
    });
  });

  // ── FLogMixin ────────────────────────────────────────────────────────

  group('FLogMixin', () {
    test('tag equals runtimeType.toString()', () {
      final svc = _TestService();
      svc.doWork();
      expect(FLog.history.first.tag, '_TestService');
    });
  });

  // ── FLogStorage / history ────────────────────────────────────────────

  group('history', () {
    test('clearHistory empties the buffer', () {
      FLog.d('a');
      FLog.d('b');
      FLog.clearHistory();
      expect(FLog.history, isEmpty);
    });

    test('respects maxStoredLogs', () {
      FLog.init(persistLogs: true, maxStoredLogs: 3, autoLogErrors: false);
      FLog.clearHistory();
      for (var i = 0; i < 5; i++) {
        FLog.d('msg $i');
      }
      expect(FLog.history.length, 3);
      expect(FLog.history.last.message, 'msg 4');
    });
  });

  // ── export ───────────────────────────────────────────────────────────

  group('export', () {
    test('exportAsJson returns valid JSON array', () {
      FLog.i('export me', tag: 'Export');
      final json = FLog.exportAsJson();
      expect(json, startsWith('['));
      expect(json, contains('"level"'));
      expect(json, contains('"message"'));
    });

    test('exportAsText returns non-empty string', () {
      FLog.i('text export', tag: 'Export');
      final text = FLog.exportAsText();
      expect(text, contains('text export'));
    });

    test('exportAsJson on empty history returns []', () {
      final json = FLog.exportAsJson();
      expect(json.trim(), equals('[]'));
    });
  });

  // ── themes ───────────────────────────────────────────────────────────

  group('FLogTheme', () {
    test('minimal has showBadgeBackground = false', () {
      expect(FLogTheme.minimal.showBadgeBackground, isFalse);
    });

    test('futuristic has showBadgeBackground = true', () {
      expect(FLogTheme.futuristic.showBadgeBackground, isTrue);
    });

    test('minimal has showSectionDividers = false', () {
      expect(FLogTheme.minimal.showSectionDividers, isFalse);
    });

    test('futuristic has showSectionDividers = true', () {
      expect(FLogTheme.futuristic.showSectionDividers, isTrue);
    });

    test('futuristic has showIcons = true', () {
      expect(FLogTheme.futuristic.showIcons, isTrue);
    });

    test('minimal has showIcons = false', () {
      expect(FLogTheme.minimal.showIcons, isFalse);
    });
  });

  // ── printer output differences ────────────────────────────────────────

  group('printer output', () {
    test('minimal and futuristic produce different output for the same record',
        () {
      final record = FLogRecord(
        level: FLogLevel.info,
        tag: 'TestTag',
        message: 'Hello world',
        timestamp: DateTime(2024, 1, 1, 10, 30, 0, 123),
      );

      const minimalPrinter = MinimalPrinter(FLogTheme.minimal);
      const futuristicPrinter = FuturisticPrinter(FLogTheme.futuristic);

      final minimalOutput = minimalPrinter.format(record).join('\n');
      final futuristicOutput = futuristicPrinter.format(record).join('\n');

      expect(minimalOutput, isNot(equals(futuristicOutput)));
    });

    test('futuristic output contains section divider characters', () {
      final record = FLogRecord(
        level: FLogLevel.info,
        tag: 'TestTag',
        message: 'Test',
        timestamp: DateTime(2024, 1, 1, 10, 30, 0),
      );
      const printer = FuturisticPrinter(FLogTheme.futuristic);
      final output = printer.format(record).join('\n');
      expect(output, contains('━'));
    });

    test('minimal output does not contain section divider characters', () {
      final record = FLogRecord(
        level: FLogLevel.info,
        tag: 'TestTag',
        message: 'Test',
        timestamp: DateTime(2024, 1, 1, 10, 30, 0),
      );
      const printer = MinimalPrinter(FLogTheme.minimal);
      final output = printer.format(record).join('\n');
      expect(output, isNot(contains('━')));
    });
  });

  // ── FLogRecord.toJson ────────────────────────────────────────────────

  group('FLogRecord.toJson', () {
    test('contains required fields', () {
      final r = FLogRecord(
        level: FLogLevel.warn,
        tag: 'JsonTest',
        message: 'test json',
        timestamp: DateTime(2024, 6, 15, 12),
      );
      final json = r.toJson();
      expect(json['level'], 'warn');
      expect(json['tag'], 'JsonTest');
      expect(json['message'], 'test json');
      expect(json['timestamp'], isA<String>());
    });

    test('optional fields are omitted when null', () {
      final r = FLogRecord(
        level: FLogLevel.debug,
        tag: 'T',
        message: 'm',
        timestamp: DateTime.now(),
      );
      final json = r.toJson();
      expect(json.containsKey('error'), isFalse);
      expect(json.containsKey('stackTrace'), isFalse);
      expect(json.containsKey('data'), isFalse);
    });
  });
}

// ── Test helper ──────────────────────────────────────────────────────────────

class _TestService with FLogMixin {
  // Explicit `this.` required to call the mixin method rather than the
  // identically-named top-level shorthand function brought in by the import.
  void doWork() => this.logD('working'); // ignore: unnecessary_this
}
