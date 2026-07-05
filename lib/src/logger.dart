/// Interface for logging library activities and errors.
///
/// Implement this interface to integrate with your application's logging
/// framework (e.g. `logger`, `logging`, `debugPrint`, or a custom solution).
///
/// ## Usage Example:
/// ```dart
/// class MyLogger implements Logger {
///   @override
///   void debug(String message) => debugPrint('PulseMQTT D: $message');
///   @override
///   void info(String message) => debugPrint('PulseMQTT I: $message');
///   @override
///   void warning(String message) => debugPrint('PulseMQTT W: $message');
///   @override
///   void error(String message, [Object? throwable]) =>
///       debugPrint('PulseMQTT E: $message $throwable');
/// }
/// ```
///
/// See also:
///  * [PulseMqttKitBridge.getLogger]
abstract class Logger {
  /// Logs a debug message. Use for detailed diagnostic information.
  void debug(String message);

  /// Logs an informational message about application flow.
  void info(String message);

  /// Logs an error message with an optional [throwable].
  void error(String message, [Object? throwable]);

  /// Logs a warning about a potentially harmful situation.
  void warning(String message);
}
