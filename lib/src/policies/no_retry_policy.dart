import 'retry_policy.dart';

/// No retry policy.
///
/// Disables retries completely — the command is executed once and never retried.
///
/// Useful when:
///  * The operation should only be tried once (fire-and-forget).
///  * You want strict control over retries from outside (manual re-submission).
class NoRetryPolicy extends RetryPolicy {
  NoRetryPolicy() : super(maxRetries: 0);

  @override
  int getDelayMillis(int attempt) => 0;

  @override
  String getDescription() => 'NoRetryPolicy';
}
