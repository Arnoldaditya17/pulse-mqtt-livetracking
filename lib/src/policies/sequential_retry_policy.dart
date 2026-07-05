import 'retry_policy.dart';

/// Sequential retry policy with fixed delay between attempts.
///
/// Each retry waits the same amount of time.
///
/// Example: With delay=1000ms, maxRetries=3
///  * Attempt 1: Immediate
///  * Attempt 2: Wait 1000ms
///  * Attempt 3: Wait 1000ms
///  * Attempt 4: Wait 1000ms
class SequentialRetryPolicy extends RetryPolicy {
  SequentialRetryPolicy({
    required super.maxRetries,
    required int delayMillis,
    super.excludedExceptionCodes,
  })  : _delayMillis = delayMillis,
        super(baseDelayMillis: delayMillis);

  final int _delayMillis;

  @override
  int getDelayMillis(int attempt) => _delayMillis;

  @override
  String getDescription() =>
      'SequentialRetryPolicy(maxRetries: $maxRetries, delay: ${_delayMillis}ms)';
}
