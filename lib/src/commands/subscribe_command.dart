import '../data/command_result.dart';
import '../data/command_result_data.dart';
import '../data/topic_type_config.dart';
import '../data/validation_result.dart';
import '../mqtt_client/dart_mqtt_client_internal.dart';
import '../policies/retry_policy.dart';
import '../utils/mqtt_topic_validator.dart';
import 'command_type.dart';
import 'mqtt_command.dart';

/// Command to subscribe to one or more MQTT topics.
///
/// Subscribes to topics with type-safe message deserialization. Each topic is
/// configured with its expected message type, QoS level, and deserializer.
///
/// ## Usage Example:
/// ```dart
/// final subscribeCommand = SubscribeCommand(
///   topicConfigs: {
///     'orders/updates': TopicTypeConfig<OrderUpdate>(
///       typeLabel: 'OrderUpdate',
///       deserializer: OrderUpdate.fromJson,
///       qosLevel: QOSLevel.qos1,
///     ),
///     'rider/location': TopicTypeConfig<String>(qosLevel: QOSLevel.qos0),
///   },
///   retryPolicy: RetryPolicy.exponential(maxRetries: 3, baseDelayMillis: 1000),
/// );
///
/// pulseMqttKit.submitCommand(subscribeCommand);
/// ```
///
/// See also:
///  * [TopicTypeConfig]
///  * [UnsubscribeCommand]
///  * [QOSLevel]
///  * [RetryPolicy]
class SubscribeCommand extends MqttCommand {
  SubscribeCommand({
    required this.topicConfigs,
    RetryPolicy? retryPolicy,
    int commandTimeoutMillis = 60000,
    List<MqttCommand> dependencies = const [],
    this.userContext,
  }) : super(
          type: CommandType.subscribe,
          retryPolicy: retryPolicy ?? RetryPolicy.none(),
          commandTimeoutMillis: commandTimeoutMillis,
          dependencies: dependencies,
        );

  /// Map of topic filters to their type configurations.
  final Map<String, TopicTypeConfig> topicConfigs;

  /// Optional context object passed back in callbacks.
  final Object? userContext;

  @override
  ValidationResult validate() =>
      MqttTopicValidator.validateSubscribeTopics(topicConfigs.keys.toList());

  @override
  Future<CommandResult> execute(
    DartMqttClientInternal? mqttClient,
    Map<String, TopicTypeConfig> activeSubscriptions,
  ) async {
    try {
      return await mqttClient?.subscribeToMultipleTopics(
            topicConfigs,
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
