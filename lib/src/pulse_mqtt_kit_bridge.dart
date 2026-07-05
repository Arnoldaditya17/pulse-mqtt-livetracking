import 'health/health_monitoring_config.dart';
import 'logger.dart';
import 'network/network_monitoring_config.dart';

/// Bridge interface for providing dependencies and configuration to the MQTT
/// library.
///
/// Implement this interface to provide the library with a logger and monitoring
/// configuration. This abstraction keeps the library independent of specific
/// implementations.
///
/// ## Dart vs. Kotlin note
/// The Kotlin bridge also supplied a Gson instance and a CoroutineScope. In
/// Dart, JSON is decoded internally with `dart:convert`, and the event loop
/// replaces the coroutine scope — so those are gone. [enableJsonDeserialization]
/// replaces the "is Gson present?" check: when false, messages are always
/// delivered as plain strings.
///
/// ## Usage Example:
/// ```dart
/// class MyBridge implements PulseMqttKitBridge {
///   @override
///   Logger? getLogger() => MyLogger();
///
///   @override
///   bool get enableJsonDeserialization => true;
///
///   @override
///   HealthMonitoringConfig? getHealthMonitoringConfig() =>
///       HealthMonitoringConfig(monitoringFreqSeconds: 30);
///
///   @override
///   NetworkMonitoringConfig getNetworkConfig() =>
///       const NetworkMonitoringConfig(enabled: true);
/// }
/// ```
///
/// See also:
///  * [PulseMqttKit.initialize]
///  * [Logger]
abstract class PulseMqttKitBridge {
  /// Provides a logger instance for internal library logging.
  ///
  /// Return `null` to disable logging.
  Logger? getLogger();

  /// Whether incoming messages should be JSON-decoded and passed to the
  /// registered [TopicTypeConfig] deserializers.
  ///
  /// When false, messages are always delivered as plain strings. Analogous to
  /// returning a null Gson instance in the Kotlin library.
  bool get enableJsonDeserialization => true;

  /// Provides configuration for health monitoring.
  ///
  /// Return `null` to disable health monitoring.
  HealthMonitoringConfig? getHealthMonitoringConfig();

  /// Provides configuration for network connectivity monitoring.
  NetworkMonitoringConfig getNetworkConfig() => const NetworkMonitoringConfig();
}
