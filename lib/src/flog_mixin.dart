import 'flog.dart';

/// A mixin that adds conveniently typed logging methods to any class,
/// automatically tagging each log line with the class's `runtimeType`.
///
/// ```dart
/// class ProductService with FLogMixin {
///   void fetchProducts() {
///     logD('Fetching products...'); // tag = "ProductService"
///   }
/// }
/// ```
mixin FLogMixin {
  /// The tag automatically derived from the class's [runtimeType].
  String get _tag => runtimeType.toString();

  /// Logs a [FLogLevel.debug] message tagged with this class name.
  void logD(String msg, {Map<String, dynamic>? data}) =>
      FLog.d(msg, tag: _tag, data: data);

  /// Logs a [FLogLevel.info] message tagged with this class name.
  void logI(String msg, {Map<String, dynamic>? data}) =>
      FLog.i(msg, tag: _tag, data: data);

  /// Logs a [FLogLevel.warn] message tagged with this class name.
  void logW(String msg, {Map<String, dynamic>? data}) =>
      FLog.w(msg, tag: _tag, data: data);

  /// Logs a [FLogLevel.error] message tagged with this class name.
  void logE(String msg, {Object? error, StackTrace? stackTrace}) =>
      FLog.e(msg, tag: _tag, error: error, stackTrace: stackTrace);

  /// Logs a [FLogLevel.fatal] message tagged with this class name.
  void logF(String msg, {Object? error, StackTrace? stackTrace}) =>
      FLog.f(msg, tag: _tag, error: error, stackTrace: stackTrace);
}
