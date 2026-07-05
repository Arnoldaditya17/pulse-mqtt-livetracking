import '../data/command_result.dart';
import '../data/command_result_data.dart';
import '../data/topic_type_config.dart';
import '../data/validation_result.dart';
import '../mqtt_client/dart_mqtt_client_internal.dart';
import '../policies/retry_policy.dart';
import '../utils/mqtt_topic_validator.dart';
import 'command_type.dart';
import 'mqtt_command.dart';

/// Command to unsubscribe from MQTT topics.
///
/// Removes subscriptions from specified topics. If the [topics] list is empty,
/// it unsubscribes from all currently active subscriptions.
///
/// ## Behavior:
///  * If [topics] is empty: unsubscribes from ALL active subscriptions.
///  * If [topics] contains topics: unsubscribes from those + active ones.
///  * Topics not currently subscribed are ignored without error.
///
/// See also:
///  * [SubscribeCommand]
///  * [RetryPolicy]
class UnsubscribeCommand extends MqttCommand {
  UnsubscribeCommand({
    List<String>? topics,
    RetryPolicy? retryPolicy,
    int commandTimeoutMillis = 60000,
    List<MqttCommand> dependencies = const [],
    this.userContext,
  })  : topics = topics ?? [],
        super(
          type: CommandType.unsubscribe,
          retryPolicy: retryPolicy ?? RetryPolicy.none(),
          commandTimeoutMillis: commandTimeoutMillis,
          dependencies: dependencies,
        );

  /// Topic filters to unsubscribe from. Empty means unsubscribe from all.
  final List<String> topics;

  /// Optional context object passed back in callbacks.
  final Object? userContext;

  @override
  ValidationResult validate() =>
      MqttTopicValidator.validateSubscribeTopics(topics);

  @override
  Future<CommandResult> execute(
    DartMqttClientInternal? mqttClient,
    Map<String, TopicTypeConfig> activeSubscriptions,
  ) async {
    try {
      // If no topics specified, unsubscribe from all active subscriptions,
      // mirroring the Kotlin behaviour of merging active subscription keys in.
      topics.addAll(activeSubscriptions.keys);

      return await mqttClient?.unsubscribe(
            topics,
            userContext: userContext,
            commandId: id,
          ) ??
          const None(totalTimeMillis: 0);
    } catch (e) {
      return Failure(
        error: e,
        data: CommandResultData(userContext: userContext, commandId: id),
        totalTimeMillis: 0,
      );
    }
  }
}
