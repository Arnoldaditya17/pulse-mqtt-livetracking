import 'health_monitoring_type.dart';

/// Configuration for MQTT connection health monitoring.
///
/// Defines how often health checks should run, which monitoring strategy to
/// use, and the callback to invoke for performing health verification.
class HealthMonitoringConfig {
  HealthMonitoringConfig({
    this.monitoringFreqSeconds = 30,
    this.type = HealthMonitoringType.workManager,
    this.healthCheck,
  });

  /// Interval between health checks in seconds. Default is 30 seconds.
  final int monitoringFreqSeconds;

  /// The monitoring strategy to use. Default is
  /// [HealthMonitoringType.workManager].
  final HealthMonitoringType type;

  /// Callback invoked to perform health checks. Should verify the connection
  /// and trigger recovery if needed. When null, the kit's built-in connection
  /// health check is used.
  void Function()? healthCheck;
}
