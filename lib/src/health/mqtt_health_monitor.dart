import 'health_monitoring_strategy.dart';

/// Facade for managing MQTT connection health monitoring.
///
/// Delegates to the configured [HealthMonitoringStrategy] to start and stop
/// periodic health checks.
class MqttHealthMonitor {
  MqttHealthMonitor(this._strategy);

  final HealthMonitoringStrategy _strategy;

  /// Starts periodic health monitoring using the configured strategy.
  void startMonitoring() => _strategy.start();

  /// Stops health monitoring and cancels all scheduled health checks.
  void stopMonitoring() => _strategy.stop();
}
