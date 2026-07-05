import 'commands/mqtt_command.dart';
import 'listeners/mqtt_updates_listener.dart';
import 'pulse_mqtt_kit_bridge.dart';
import 'pulse_mqtt_kit_internal.dart';

/// Main entry point for the Pulse MQTT library.
///
/// This class provides a simple, high-level API for managing MQTT connections,
/// subscriptions, and message publishing. It uses a command-based architecture
/// where all operations are submitted as commands that can be retried and
/// monitored.
///
/// ## Usage Example:
/// ```dart
/// final pulseMqttKit = PulseMqttKit();
/// pulseMqttKit.initialize(bridge);
///
/// // Connect to broker
/// pulseMqttKit.submitCommand(ConnectCommand(connectionOptions: options));
///
/// // Subscribe to topic
/// pulseMqttKit.submitCommand(SubscribeCommand(topicConfigs: configs));
///
/// // Listen to events
/// pulseMqttKit.addListener(myListener);
/// ```
///
/// See also:
///  * [PulseMqttKitBridge]
///  * [MqttCommand]
///  * [MqttUpdatesListener]
class PulseMqttKit {
  final PulseMqttKitInternal _internal = PulseMqttKitInternal();

  /// Initializes the MQTT client with the provided bridge.
  ///
  /// This must be called before any other operations. The [bridge] provides
  /// dependencies like the logger and monitoring configurations.
  ///
  /// ## Dart vs. Kotlin note
  /// The Android API took a `Context`; Flutter has no equivalent, so this
  /// method takes only the bridge.
  void initialize(PulseMqttKitBridge bridge) {
    _internal.initialize(bridge);
  }

  /// Submits an MQTT command for execution.
  ///
  /// Commands are executed asynchronously. Results are delivered via registered
  /// [MqttUpdatesListener] instances.
  Future<void> submitCommand(MqttCommand command) {
    return _internal.submitCommand(command);
  }

  /// Registers a listener to receive MQTT event callbacks.
  void addListener(MqttUpdatesListener listener) {
    _internal.addListener(listener);
  }

  /// Unregisters a previously registered listener.
  void removeListener(MqttUpdatesListener listener) {
    _internal.removeListener(listener);
  }

  /// Returns the current number of registered listeners.
  int getListenersCount() => _internal.getListenersCount();

  /// Checks if the MQTT client is currently connected to the broker.
  ///
  /// Returns `null` if not initialized.
  bool? isConnected() => _internal.isConnected();

  /// Checks if a connection attempt is currently in progress.
  ///
  /// Returns `null` if not initialized.
  bool? isConnecting() => _internal.isConnecting();

  /// Gracefully shuts down the MQTT client and releases all resources.
  ///
  /// This unsubscribes from all topics, disconnects from the broker, stops
  /// health and network monitoring, and clears all listeners.
  ///
  /// [postShutDownExecution] is an optional callback invoked after shutdown.
  Future<void> shutDown([void Function()? postShutDownExecution]) {
    return _internal.shutDown(postShutDownExecution);
  }

  /// Starts periodic health monitoring of the MQTT connection.
  void startHealthMonitoring() {
    _internal.startHealthMonitoring();
  }

  /// Stops the health monitoring process.
  void stopHealthMonitoring() {
    _internal.stopHealthMonitoring();
  }
}
