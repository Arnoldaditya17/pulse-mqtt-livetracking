import 'commands/connect_command.dart';
import 'commands/mqtt_command.dart';
import 'data/connection_options.dart';
import 'health/mqtt_health_monitor.dart';
import 'health/timer_monitoring_provider.dart';
import 'listeners/mqtt_updates_listener.dart';
import 'mqtt_command_handler.dart';
import 'mqtt_updates_listener_manager.dart';
import 'policies/retry_policy.dart';
import 'pulse_mqtt_kit_bridge.dart';

/// Internal implementation of PulseMqttKit managing MQTT operations, listeners,
/// and health monitoring.
class PulseMqttKitInternal {
  PulseMqttKitBridge? _bridge;
  MqttUpdatesListenerManager? _listenerManager;
  MqttCommandHandler? _commandHandler;
  MqttHealthMonitor? _healthMonitor;

  void initialize(PulseMqttKitBridge bridge) {
    _bridge = bridge;
    bridge.getLogger()?.info('Initializing MqttKitInternal');
    _listenerManager = MqttUpdatesListenerManager(bridge);
    _commandHandler = MqttCommandHandler(_listenerManager, bridge);
    _commandHandler?.initialize();
    bridge.getLogger()?.info('MqttKitInternal initialization completed');
  }

  void stopHealthMonitoring() {
    _healthMonitor?.stopMonitoring();
    _bridge?.getLogger()?.info('Health monitoring stopped');
  }

  void startHealthMonitoring() {
    final config = _bridge?.getHealthMonitoringConfig();
    if (config == null) return;
    _bridge?.getLogger()?.info('Initializing health monitoring');

    void mqttConnectionHealthCheck() {
      if (_commandHandler?.isConnected() != true) {
        _bridge?.getLogger()?.warning(
              'Health check: Mqtt not connected, triggering reconnect via health monitor',
            );
        final options = _commandHandler?.getConnectionOptions();
        if (options != null) {
          _connect(options);
        }
      } else {
        _bridge?.getLogger()?.debug('Health check: Mqtt connection is healthy');
      }
    }

    final healthCheck = config.healthCheck ?? mqttConnectionHealthCheck;
    // Both HealthMonitoringTypes map to the timer provider in Flutter; see
    // TimerMonitoringProvider for the rationale.
    final strategy = TimerMonitoringProvider(config, healthCheck);

    _healthMonitor = MqttHealthMonitor(strategy);
    _healthMonitor?.startMonitoring();
    _bridge?.getLogger()?.info('MQTT health monitoring setup completed');
  }

  Future<void> submitCommand(MqttCommand command) async {
    _bridge?.getLogger()?.debug('Submitting command: ${command.type}');
    await _commandHandler?.submitCommand(command);
  }

  void addListener(MqttUpdatesListener listener) {
    _bridge?.getLogger()?.debug('Adding listener: ${listener.runtimeType}');
    _listenerManager?.addListener(listener);
  }

  void removeListener(MqttUpdatesListener listener) {
    _bridge?.getLogger()?.debug('Removing listener: ${listener.runtimeType}');
    _listenerManager?.removeListener(listener);
  }

  int getListenersCount() => _listenerManager?.getListenersCount() ?? 0;

  Future<void> _connect(ConnectionOptions connectionOptions) async {
    _bridge?.getLogger()?.info(
          'Initiating connection to ${connectionOptions.serverUri}',
        );
    await _commandHandler?.submitCommand(
      ConnectCommand(
        connectionOptions: connectionOptions,
        retryPolicy: RetryPolicy.none(),
      ),
    );
  }

  bool? isConnected() => _commandHandler?.isConnected();

  bool? isConnecting() => _commandHandler?.isConnecting();

  Future<void> shutDown([void Function()? postShutDownExecution]) async {
    _bridge?.getLogger()?.info('Initiating shutdown of mqtt sdk....');
    _healthMonitor?.stopMonitoring();
    await _commandHandler?.shutdown();
    _listenerManager?.cleanup();
    _bridge?.getLogger()?.info('Mqtt sdk shutdown completed !!!');
    postShutDownExecution?.call();
  }
}
