/// `flutter_log_interceptor` — The smart, zero-setup logging layer for Flutter.
///
/// ## Getting started
///
/// Call [FLog.init] once in `main()`:
///
/// ```dart
/// void main() {
///   FLog.init();
///   runApp(MyApp());
/// }
/// ```
///
/// ## Logging
///
/// Use the global shorthand functions anywhere:
///
/// ```dart
/// logD('Debug message');
/// logI('User logged in');
/// logW('Token expiring soon');
/// logE('Payment failed', error: e, st: stackTrace);
/// ```
///
/// Or use the class methods directly:
///
/// ```dart
/// FLog.d('message', tag: 'MyService');
/// ```
///
/// ## Mixin
///
/// ```dart
/// class MyService with FLogMixin {
///   void doWork() => logD('Working…'); // tag = "MyService"
/// }
/// ```
///
/// ## HTTP interception
///
/// ```dart
/// // Dio
/// dio.interceptors.add(FLogDioInterceptor());
///
/// // dart:http
/// final client = FLogHttpClient();
/// ```
library;

export 'src/flog.dart'
    show
        FLog,
        FLogTrigger,
        FLogNavigatorObserver,
        FLogGoRouterObserver,
        logD,
        logI,
        logW,
        logE,
        logF;
export 'src/flog_level.dart';
export 'src/flog_mixin.dart';
export 'src/flog_record.dart';
export 'src/flog_storage.dart';
export 'src/flog_theme.dart';
export 'src/flog_overlay.dart';
export 'src/http/flog_dio_interceptor.dart';
export 'src/http/flog_http_interceptor.dart';
export 'src/printer/flog_printer.dart';
export 'src/printer/futuristic_printer.dart';
export 'src/printer/minimal_printer.dart';
