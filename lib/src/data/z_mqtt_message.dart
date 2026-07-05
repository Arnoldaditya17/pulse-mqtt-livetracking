import 'mqtt_limits.dart';

/// Represents an MQTT message for publishing.
///
/// This class encapsulates the topic and payload of an MQTT message to be
/// published to the broker.
///
/// ## Usage Example:
/// ```dart
/// // Simple text message
/// final statusMessage = ZMqttMessage(
///   topic: 'device/123/status',
///   payload: 'online',
/// );
///
/// // Structured JSON message
/// final orderMessage = ZMqttMessage(
///   topic: 'orders/123/updates',
///   payload: jsonEncode(orderUpdate.toJson()),
/// );
/// ```
///
/// See also:
///  * [PublishCommand]
///  * [QOSLevel]
class ZMqttMessage {
  ZMqttMessage({
    required this.topic,
    required this.payload,
    this.limits = const MqttLimits(),
  });

  /// The MQTT topic to publish to (required, non-empty).
  String topic;

  /// The message payload as a UTF-8 string (required, non-empty).
  String payload;

  /// Size limits validated before publishing.
  final MqttLimits limits;
}
