import 'dart:math' as math;

import 'retry_policy.dart';

/// Exponential backoff retry policy.
///
/// Each retry waits exponentially longer than the previous one.
///
/// Example: With baseDelay=1000ms, maxRetries=3
///  * Attempt 1: Immediate
///  * Attempt 2: Wait 1000ms (1s)
///  * Attempt 3: Wait 2000ms (2s)
///  * Attempt 4: Wait 4000ms (4s)
class ExponentialRetryPolicy extends RetryPolicy {
  ExponentialRetryPolicy({
    required super.maxRetries,
    required super.baseDelayMillis,
    required this.maxDelayMillis,
    super.excludedExceptionCodes,
  });

  final int maxDelayMillis;

  @override
  int getDelayMillis(int attempt) {
    final exponentialDelay = (baseDelayMillis * math.pow(2.0, attempt)).toInt();
    return exponentialDelay > maxDelayMillis
        ? maxDelayMillis
        : exponentialDelay;
  }

  @override
  String getDescription() =>
      'ExponentialRetryPolicy(maxRetries: $maxRetries, baseDelay: ${baseDelayMillis}ms, maxDelay: ${maxDelayMillis}ms)';
}
