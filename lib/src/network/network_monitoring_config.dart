/// Configuration for network connectivity monitoring.
///
/// When enabled, the library monitors network state changes and notifies
/// listeners about connectivity status via
/// [MqttUpdatesListener.onInternetConnectionStatusChanged], and can trigger
/// automatic reconnection when connectivity is restored.
class NetworkMonitoringConfig {
  const NetworkMonitoringConfig({this.enabled = false});

  /// Whether network monitoring is active.
  final bool enabled;
}
