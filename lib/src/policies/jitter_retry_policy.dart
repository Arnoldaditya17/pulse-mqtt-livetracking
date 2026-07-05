import 'dart:math' as math;

import 'retry_policy.dart';

/// Jitter retry policy.
///
/// Wraps another retry policy (like [ExponentialRetryPolicy]) and adds
/// randomness (jitter) to avoid the "thundering herd" effect where many clients
/// retry at exactly the same time.
///
/// Example:
///  * Base policy: ExponentialRetryPolicy(baseDelay=1000ms)
///  * JitterFactor: 0.1 (10%)
///  * Attempt 2: Wait ~1000ms ± 10% (between 900ms and 1100ms)
///  * Attempt 3: Wait ~2000ms ± 10% (between 1800ms and 2200ms)
class JitterRetryPolicy extends RetryPolicy {
  JitterRetryPolicy({
    required RetryPolicy basePolicy,
    this.jitterFactor = 0.1,
    super.excludedExceptionCodes,
  })  : _basePolicy = basePolicy,
        assert(
          jitterFactor >= 0.0 && jitterFactor <= 1.0,
          'Jitter factor must be between 0.0 and 1.0, got $jitterFactor',
        ),
        super(
          maxRetries: basePolicy.maxRetries,
          baseDelayMillis: basePolicy.baseDelayMillis,
        );

  final RetryPolicy _basePolicy;
  final double jitterFactor;

  static final math.Random _random = math.Random();

  @override
  int getDelayMillis(int attempt) {
    final baseDelay = _basePolicy.getDelayMillis(attempt);
    return baseDelay + _calculateJitter(baseDelay);
  }

  int _calculateJitter(int baseDelay) {
    final jitterRange = (baseDelay * jitterFactor).toInt();
    if (jitterRange == 0) return 0;
    // Random long in [-jitterRange, jitterRange], matching Kotlin's
    // Random.nextLong(-jitterRange, jitterRange + 1).
    return _random.nextInt(2 * jitterRange + 1) - jitterRange;
  }

  @override
  String getDescription() =>
      'JitterRetryPolicy(base: ${_basePolicy.getDescription()}, jitter: ${jitterFactor * 100}%)';
}
