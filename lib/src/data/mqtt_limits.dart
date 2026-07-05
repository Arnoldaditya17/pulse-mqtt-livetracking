/// Size limits applied to outbound MQTT messages.
class MqttLimits {
  const MqttLimits({
    this.maxMessageSize = 256 * 1024, // 256 KB
  });

  /// Maximum allowed payload size in bytes.
  final int maxMessageSize;
}
