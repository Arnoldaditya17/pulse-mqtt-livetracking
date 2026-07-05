import '../commands/mqtt_command.dart';
import '../data/command_result.dart';
import '../topic_message.dart';

/// Listener mixin for receiving MQTT client events and command results.
///
/// Mix this into a class (or `with MqttUpdatesListener`) to receive callbacks
/// for various MQTT events including command lifecycle, connection state
/// changes, message reception, and network status. All methods have default
/// empty implementations, allowing selective override.
///
/// ## Usage Example:
/// ```dart
/// class MyMqttListener with MqttUpdatesListener {
///   @override
///   void onCommandSuccess(MqttCommand command, Success result) {
///     print('Command succeeded: ${command.type}');
///   }
///
///   @override
///   void onMqttMessageReceived(String? topic, String? payload,
///       [TopicMessage? topicMessage]) {
///     if (topicMessage is Deserialized) {
///       // handle typed data: topicMessage.data
///     }
///   }
/// }
///
/// pulseMqttKit.addListener(MyMqttListener());
/// ```
///
/// See also:
///  * [PulseMqttKit.addListener]
///  * [PulseMqttKit.removeListener]
///  * [CommandResult]
///  * [TopicMessage]
mixin MqttUpdatesListener {
  /// Called when a command is submitted for execution.
  void onCommandSubmitted(MqttCommand command) {}

  /// Called when a command completes successfully.
  void onCommandSuccess(MqttCommand command, Success result) {}

  /// Called when a command fails after exhausting retries.
  void onCommandFailure(MqttCommand command, Failure result) {}

  /// Called when a command is ignored due to current state.
  void onCommandIgnored(MqttCommand command, Ignored result) {}

  /// Called when a command returns a None result (e.g. client unavailable).
  void onCommandNone(MqttCommand command, None result) {}

  /// Called when connection to the MQTT broker is lost unexpectedly.
  void onMqttConnectionLost(Object? cause) {}

  /// Called when a message is received on a subscribed topic.
  ///
  /// If the topic has a registered [TopicTypeConfig], the message is
  /// deserialized and available via [topicMessage]. Otherwise, only the raw
  /// topic and payload are provided.
  void onMqttMessageReceived(
    String? topic,
    String? payload, [
    TopicMessage? topicMessage,
  ]) {}

  /// Called when message delivery to the broker is confirmed (QoS 1 and 2).
  void onMqttDeliveryComplete(String token) {}

  /// Called when connection to the broker is established or re-established.
  ///
  /// [reconnect] is `true` for a reconnection, `false` for an initial
  /// connection.
  void onMqttConnectComplete(bool reconnect, String? serverUri) {}

  /// Called when internet connectivity status changes.
  ///
  /// Only called if network monitoring is enabled in configuration.
  void onInternetConnectionStatusChanged({required bool isConnected}) {}
}
