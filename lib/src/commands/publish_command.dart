import 'dart:convert';

import '../data/command_result.dart';
import '../data/command_result_data.dart';
import '../data/qos_level.dart';
import '../data/topic_type_config.dart';
import '../data/validation_result.dart';
import '../data/z_mqtt_message.dart';
import '../mqtt_client/dart_mqtt_client_internal.dart';
import '../policies/retry_policy.dart';
import '../utils/mqtt_topic_validator.dart';
import 'command_type.dart';
import 'mqtt_command.dart';

/// Command to publish a message to an MQTT topic.
///
/// Publishes a message to the specified topic with the chosen Quality of
/// Service (QoS) level. Supports retry policies for handling transient
/// failures.
///
/// ## Usage Example:
/// ```dart
/// final publishCommand = PublishCommand(
///   message: ZMqttMessage(
///     topic: 'orders/123/status',
///     payload: '{"orderId": "123", "status": "delivered"}',
///   ),
///   qos: QOSLevel.qos1,
///   retryPolicy: RetryPolicy.exponential(maxRetries: 3, baseDelayMillis: 1000),
/// );
///
/// pulseMqttKit.submitCommand(publishCommand);
/// ```
///
/// See also:
///  * [ZMqttMessage]
///  * [QOSLevel]
///  * [RetryPolicy]
class PublishCommand extends MqttCommand {
  PublishCommand({
    required this.message,
    required this.qos,
    this.userContext,
    int commandTimeoutMillis = 60000,
    RetryPolicy? retryPolicy,
    List<MqttCommand> dependencies = const [],
  }) : super(
          type: CommandType.publish,
          retryPolicy: retryPolicy ?? RetryPolicy.none(),
          commandTimeoutMillis: commandTimeoutMillis,
          dependencies: dependencies,
        );

  /// The message to publish, containing topic and payload.
  final ZMqttMessage message;

  /// Quality of Service level for message delivery.
  final QOSLevel qos;

  /// Optional context object passed back in callbacks.
  final Object? userContext;

  @override
  ValidationResult validate() {
    if (message.payload.isEmpty) {
      return const Invalid('Message payload cannot be empty');
    }

    final payloadSize = utf8.encode(message.payload).length;
    if (payloadSize > message.limits.maxMessageSize) {
      return Invalid(
        'Message payload exceeds maximum size of ${message.limits.maxMessageSize} bytes (actual: $payloadSize bytes)',
      );
    }

    return MqttTopicValidator.validatePublishTopics([message.topic]);
  }

  @override
  Future<CommandResult> execute(
    DartMqttClientInternal? mqttClient,
    Map<String, TopicTypeConfig> activeSubscriptions,
  ) async {
    try {
      return await mqttClient?.publish(
            message,
            qos,
            userContext: userContext,
            commandId: id,
          ) ??
          const None(totalTimeMillis: 0);
    } catch (t) {
      return Failure(
        error: t,
        data: CommandResultData(userContext: userContext, commandId: id),
        totalTimeMillis: 0,
      );
    }
  }
}
