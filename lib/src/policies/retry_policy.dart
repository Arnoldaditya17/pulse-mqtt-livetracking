import '../data/mqtt_exception_code.dart';
import 'exponential_retry_policy.dart';
import 'jitter_retry_policy.dart';
import 'no_retry_policy.dart';
import 'sequential_retry_policy.dart';

/// Abstract base class defining retry behavior for failed MQTT commands.
///
/// Retry policies determine whether a failed command should be retried, how
/// long to wait between attempts, and which exceptions should bypass retry
/// logic entirely.
///
/// ## Available Policies:
///
/// ### Sequential (Fixed Delay)
/// ```dart
/// RetryPolicy.sequential(maxRetries: 3, delayMillis: 2000);
/// ```
///
/// ### Exponential Backoff
/// ```dart
/// RetryPolicy.exponential(maxRetries: 5, baseDelayMillis: 1000, maxDelayMillis: 60000);
/// ```
///
/// ### Jitter
/// ```dart
/// RetryPolicy.jitter(jitterFactor: 0.2, basePolicy: RetryPolicy.exponential());
/// ```
///
/// ### None
/// ```dart
/// RetryPolicy.none();
/// ```
///
/// ## Exception Exclusion:
/// Certain errors should not be retried (e.g. authentication failures):
/// ```dart
/// RetryPolicy.exponential(
///   maxRetries: 3,
///   excludedExceptionCodes: {MqttExceptionCode.reasonCodeNotAuthorized},
/// );
/// ```
///
/// See also:
///  * [SequentialRetryPolicy]
///  * [ExponentialRetryPolicy]
///  * [JitterRetryPolicy]
///  * [NoRetryPolicy]
///  * [MqttExceptionCode]
abstract class RetryPolicy {
  RetryPolicy({
    required this.maxRetries,
    this.baseDelayMillis = 1000,
    Set<MqttExceptionCode> excludedExceptionCodes = const {},
  }) : _excludedExceptionCodes = excludedExceptionCodes;

  /// Maximum number of retry attempts.
  final int maxRetries;

  /// Base delay in milliseconds (interpretation varies by policy).
  final int baseDelayMillis;

  /// MQTT exception codes that should bypass retry logic.
  final Set<MqttExceptionCode> _excludedExceptionCodes;

  /// Calculates the delay before the next retry attempt.
  ///
  /// [attempt] is the current attempt number.
  int getDelayMillis(int attempt);

  /// Determines whether a command should be retried after a failure.
  ///
  /// Checks two conditions:
  ///  1. Whether the exception code is in the exclusion list.
  ///  2. Whether max retries have been exhausted.
  bool shouldRetry(int attempt, [Object? exception]) {
    if (exception != null) {
      final exceptionCode = MqttExceptionCode.fromException(exception);
      if (_excludedExceptionCodes.contains(exceptionCode)) {
        return false;
      }
    }
    return attempt < maxRetries;
  }

  /// Returns a human-readable description of this retry policy.
  String getDescription() =>
      '$runtimeType(maxRetries: $maxRetries, baseDelay: ${baseDelayMillis}ms)';

  /// Creates a sequential (fixed delay) retry policy.
  static RetryPolicy sequential({
    int maxRetries = 3,
    int delayMillis = 1000,
    Set<MqttExceptionCode> excludedExceptionCodes = const {},
  }) =>
      SequentialRetryPolicy(
        maxRetries: maxRetries,
        delayMillis: delayMillis,
        excludedExceptionCodes: excludedExceptionCodes,
      );

  /// Creates an exponential backoff retry policy.
  static RetryPolicy exponential({
    int maxRetries = 3,
    int baseDelayMillis = 1000,
    int maxDelayMillis = 2 * 60 * 1000,
    Set<MqttExceptionCode> excludedExceptionCodes = const {},
  }) =>
      ExponentialRetryPolicy(
        maxRetries: maxRetries,
        baseDelayMillis: baseDelayMillis,
        maxDelayMillis: maxDelayMillis,
        excludedExceptionCodes: excludedExceptionCodes,
      );

  /// Creates a jitter retry policy wrapping another policy.
  static RetryPolicy jitter({
    double jitterFactor = 0.1,
    RetryPolicy? basePolicy,
    Set<MqttExceptionCode> excludedExceptionCodes = const {},
  }) =>
      JitterRetryPolicy(
        basePolicy: basePolicy ??
            exponential(
              maxRetries: 3,
              baseDelayMillis: 1000,
              maxDelayMillis: 2 * 60 * 1000,
            ),
        jitterFactor: jitterFactor,
        excludedExceptionCodes: excludedExceptionCodes,
      );

  /// Creates a no-retry policy (fails on first attempt).
  static RetryPolicy none() => NoRetryPolicy();
}
