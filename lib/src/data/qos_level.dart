/// MQTT Quality of Service (QoS) levels for message delivery.
///
/// QoS levels define the guarantee of message delivery between client and broker.
/// Higher QoS levels provide stronger delivery guarantees but incur more overhead.
///
/// See also:
///  * [PublishCommand]
///  * [TopicTypeConfig]
enum QOSLevel {
  /// At most once delivery - fire and forget (fastest)
  qos0(0),

  /// At least once delivery - acknowledged (moderate)
  qos1(1),

  /// Exactly once delivery - guaranteed (slowest)
  qos2(2);

  const QOSLevel(this.value);

  /// The numeric QoS level (0, 1, or 2)
  final int value;

  /// Returns the [QOSLevel] matching [value], defaulting to [qos0].
  static QOSLevel fromValue(int value) {
    return QOSLevel.values.firstWhere(
      (level) => level.value == value,
      orElse: () => QOSLevel.qos0,
    );
  }
}
