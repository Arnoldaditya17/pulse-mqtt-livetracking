import 'dart:convert';

import 'data/topic_type_config.dart';
import 'pulse_mqtt_kit_bridge.dart';
import 'topic_message.dart';

/// Manages type mappings for MQTT topics and handles message deserialization.
///
/// Maintains a registry of topic-to-type configurations and deserializes
/// incoming messages using the config's [MessageDeserializer] based on the
/// registered types.
class MqttMessageTypeManager {
  MqttMessageTypeManager(this._bridge);

  final PulseMqttKitBridge _bridge;

  final Map<String, TopicTypeConfig> _topicTypeMap = {};
  static const int _maxPayloadSize = 256 * 1024; // 256 KB

  /// Registers a type configuration for a topic (first registration wins).
  void registerType(String topic, TopicTypeConfig config) {
    _topicTypeMap.putIfAbsent(topic, () => config);
  }

  /// Unregisters the type configuration for a topic.
  void unregisterType(String topic) {
    _topicTypeMap.remove(topic);
  }

  /// Retrieves the type configuration for a given topic.
  TopicTypeConfig? getConfigForTopic(String topic) => _topicTypeMap[topic];

  /// Clears all registered topic type mappings.
  void clear() {
    _topicTypeMap.clear();
  }

  /// Deserializes a message payload based on the topic's registered type.
  ///
  /// Returns:
  ///  * [Deserialized] if a deserializer is registered and succeeds.
  ///  * [Plain] if no type mapping exists or JSON deserialization is disabled.
  ///  * [TopicMessageError] if deserialization fails.
  TopicMessage deserializeMessage(String topic, String payload) {
    try {
      if (payload.length > _maxPayloadSize) {
        return TopicMessageError(
          payload.substring(0, payload.length < 1000 ? payload.length : 1000),
          ArgumentError('Payload exceeds maximum size'),
        );
      }

      final config = getConfigForTopic(topic);
      final deserializer = config?.deserializer;
      if (config != null &&
          deserializer != null &&
          _bridge.enableJsonDeserialization) {
        try {
          final decoded = jsonDecode(payload);
          return Deserialized(deserializer(decoded));
        } catch (throwable) {
          return TopicMessageError(payload, throwable);
        }
      } else {
        return Plain(payload);
      }
    } catch (throwable) {
      return TopicMessageError(payload, throwable);
    }
  }
}
