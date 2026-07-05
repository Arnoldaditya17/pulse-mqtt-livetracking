import 'commands/mqtt_command.dart';
import 'data/command_result.dart';
import 'listeners/mqtt_updates_listener.dart';
import 'pulse_mqtt_kit_bridge.dart';
import 'topic_message.dart';

/// Manages MQTT event listeners and dispatches events to all registered
/// listeners.
class MqttUpdatesListenerManager {
  MqttUpdatesListenerManager(this._bridge);

  final PulseMqttKitBridge _bridge;
  final List<MqttUpdatesListener> _listeners = [];

  void addListener(MqttUpdatesListener listener) {
    _listeners.add(listener);
  }

  void removeListener(MqttUpdatesListener listener) {
    _listeners.remove(listener);
  }

  int getListenersCount() => _listeners.length;

  void notifyCommandSubmitted(MqttCommand command) {
    for (final listener in List.of(_listeners)) {
      listener.onCommandSubmitted(command);
    }
  }

  void notifyCommandResult(MqttCommand command, CommandResult result) {
    final snapshot = List.of(_listeners);
    _bridge.getLogger()?.info(
          'Notifying ${snapshot.length} listeners for command: $command and result: $result',
        );
    for (final listener in snapshot) {
      switch (result) {
        case Success():
          _bridge.getLogger()?.info(
                'Sending notifying result for success and time is : ${result.totalTimeMillis}',
              );
          listener.onCommandSuccess(command, result);
        case Failure():
          _bridge.getLogger()?.info(
                'Sending notifying result for failure and time is : ${result.totalTimeMillis}',
              );
          listener.onCommandFailure(command, result);
        case Ignored():
          _bridge.getLogger()?.info(
                'Sending notifying result for ignored and time is : ${result.totalTimeMillis}',
              );
          listener.onCommandIgnored(command, result);
        case None():
          listener.onCommandNone(command, result);
      }
    }
  }

  void notifyConnectionLost(Object? cause) {
    final snapshot = List.of(_listeners);
    _bridge
        .getLogger()
        ?.info('Notifying ${snapshot.length} listeners for connection lost');
    for (final listener in snapshot) {
      listener.onMqttConnectionLost(cause);
    }
  }

  void notifyMessageReceived(
    String? topic,
    String? message,
    TopicMessage topicMessage,
  ) {
    final snapshot = List.of(_listeners);
    _bridge
        .getLogger()
        ?.info('Notifying ${snapshot.length} listeners for message received.');
    for (final listener in snapshot) {
      listener.onMqttMessageReceived(topic, message, topicMessage);
    }
  }

  void notifyInternetConnectionStatusChanged({required bool isConnected}) {
    final snapshot = List.of(_listeners);
    _bridge.getLogger()?.info(
          'Notifying ${snapshot.length} listeners for internet connection status, isConnected : $isConnected',
        );
    for (final listener in snapshot) {
      listener.onInternetConnectionStatusChanged(isConnected: isConnected);
    }
  }

  void notifyConnectComplete(bool reconnect, String? serverUri) {
    final snapshot = List.of(_listeners);
    _bridge
        .getLogger()
        ?.info('Notifying ${snapshot.length} listeners for connect complete');
    for (final listener in snapshot) {
      listener.onMqttConnectComplete(reconnect, serverUri);
    }
  }

  void notifyDeliveryComplete(String token) {
    final snapshot = List.of(_listeners);
    _bridge
        .getLogger()
        ?.info('Notifying ${snapshot.length} listeners for delivery complete');
    for (final listener in snapshot) {
      listener.onMqttDeliveryComplete(token);
    }
  }

  void cleanup() {
    _listeners.clear();
    _bridge.getLogger()?.info('MqttListenerManager cleanup completed');
  }
}
