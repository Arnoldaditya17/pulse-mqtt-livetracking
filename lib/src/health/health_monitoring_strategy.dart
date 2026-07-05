import 'health_monitoring_config.dart';

/// Abstract base class for health monitoring strategies.
///
/// Defines the contract for implementing different health monitoring
/// approaches. Subclasses implement specific scheduling mechanisms.
abstract class HealthMonitoringStrategy {
  HealthMonitoringStrategy(this.config, this.healthCheck);

  /// Configuration specifying monitoring frequency and type.
  final HealthMonitoringConfig config;

  /// Callback to invoke for performing health verification.
  final void Function() healthCheck;

  /// Starts periodic health monitoring.
  void start();

  /// Stops health monitoring and cancels all scheduled checks.
  void stop();
}
