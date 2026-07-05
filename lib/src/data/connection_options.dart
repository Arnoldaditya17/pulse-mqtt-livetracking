import 'auto_subscription_config.dart';

/// Configuration options for establishing an MQTT connection.
///
/// Encapsulates all parameters needed to connect to an MQTT broker, including
/// authentication, connection behavior, Last Will and Testament (LWT), and
/// auto-subscription settings.
///
/// ## Usage Example:
/// ```dart
/// final connectionOptions = ConnectionOptions(
///   serverUri: 'tcp://broker.example.com:1883',
///   clientId: 'rider-app-$userId',
///   username: 'mqtt_user',
///   password: 'secure_password',
///   cleanSession: false,
///   automaticReconnect: true,
///   keepAliveIntervalSeconds: 60,
///   connectionTimeoutSeconds: 30,
///   autoSubscriptionConfig: AutoSubscriptionConfig(enabled: true),
/// );
/// ```
///
/// ## Server URI Formats:
///  * TCP: `tcp://broker.example.com:1883`
///  * SSL: `ssl://broker.example.com:8883`
///  * WebSocket: `ws://broker.example.com:9001`
///  * WebSocket Secure: `wss://broker.example.com:9443`
///
/// See also:
///  * [AutoSubscriptionConfig]
///  * [ConnectCommand]
class ConnectionOptions {
  const ConnectionOptions({
    required this.serverUri,
    required this.clientId,
    this.username,
    this.password,
    this.connectionTimeoutSeconds = 60,
    this.keepAliveIntervalSeconds = 30,
    this.cleanSession = false,
    this.automaticReconnect = false,
    this.willTopic,
    this.willMessage,
    this.willQos = 1,
    this.willRetain = false,
    this.autoSubscriptionConfig = const AutoSubscriptionConfig(),
  });

  /// MQTT broker URI (required, supports tcp://, ssl://, ws://, wss://).
  final String serverUri;

  /// Unique client identifier (required).
  final String clientId;

  /// Authentication username (optional).
  final String? username;

  /// Authentication password (optional).
  final String? password;

  /// Maximum time to wait for connection (default: 60 seconds).
  final int connectionTimeoutSeconds;

  /// Interval for keep-alive ping messages (default: 30 seconds).
  final int keepAliveIntervalSeconds;

  /// Whether to start with a clean session (default: false).
  final bool cleanSession;

  /// Enable automatic reconnection on connection loss (default: false).
  final bool automaticReconnect;

  /// Topic to publish the Last Will message (optional).
  final String? willTopic;

  /// Message content for the Last Will (optional).
  final String? willMessage;

  /// QoS level for the Last Will message (default: 1).
  final int willQos;

  /// Whether the Last Will message should be retained (default: false).
  final bool willRetain;

  /// Configuration for automatic topic resubscription.
  final AutoSubscriptionConfig autoSubscriptionConfig;

  ConnectionOptions copyWith({
    AutoSubscriptionConfig? autoSubscriptionConfig,
  }) {
    return ConnectionOptions(
      serverUri: serverUri,
      clientId: clientId,
      username: username,
      password: password,
      connectionTimeoutSeconds: connectionTimeoutSeconds,
      keepAliveIntervalSeconds: keepAliveIntervalSeconds,
      cleanSession: cleanSession,
      automaticReconnect: automaticReconnect,
      willTopic: willTopic,
      willMessage: willMessage,
      willQos: willQos,
      willRetain: willRetain,
      autoSubscriptionConfig:
          autoSubscriptionConfig ?? this.autoSubscriptionConfig,
    );
  }

  @override
  String toString() {
    return 'ConnectionOptions(serverUri: $serverUri, clientId: $clientId, '
        'hasCredentials: ${username != null && password != null})';
  }
}
