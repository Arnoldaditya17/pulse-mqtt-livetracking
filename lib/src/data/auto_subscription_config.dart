import '../policies/retry_policy.dart';
import 'topic_type_config.dart';

/// Configuration for automatic topic resubscription after connection loss and
/// recovery.
///
/// Auto-subscription eliminates the need to manually resubscribe to topics
/// after network disruptions, reconnections, or broker restarts. When enabled,
/// the library automatically tracks active subscriptions and restores them
/// after reconnection.
///
/// ## How It Works:
///  1. The library maintains a subscription store of all active subscriptions.
///  2. On connection loss, subscriptions are preserved in memory.
///  3. On successful reconnection, the library automatically resubscribes.
///
/// ## Usage Example:
/// ```dart
/// final autoSubConfig = AutoSubscriptionConfig(
///   enabled: true,
///   subscribeCommandRetryPolicy: RetryPolicy.exponential(
///     maxRetries: 3,
///     baseDelayMillis: 1000,
///     maxDelayMillis: 30000,
///   ),
///   subscribeCommandTimeout: 30000,
/// );
/// ```
class AutoSubscriptionConfig {
  const AutoSubscriptionConfig({
    this.enabled = false,
    RetryPolicy? subscribeCommandRetryPolicy,
    this.subscribeCommandTimeout = 60000,
    this.subscriptionStore,
  }) : _subscribeCommandRetryPolicy = subscribeCommandRetryPolicy;

  /// Whether auto-subscription is enabled (default: false).
  final bool enabled;

  final RetryPolicy? _subscribeCommandRetryPolicy;

  /// Retry policy for failed resubscription attempts.
  RetryPolicy get subscribeCommandRetryPolicy =>
      _subscribeCommandRetryPolicy ?? RetryPolicy.none();

  /// Timeout for each resubscription attempt in milliseconds.
  final int subscribeCommandTimeout;

  /// Optional custom subscription store for pre-populating or persisting
  /// subscriptions across reconnections.
  final Map<String, TopicTypeConfig>? subscriptionStore;
}
