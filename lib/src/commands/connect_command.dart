import '../data/command_result.dart';
import '../data/command_result_data.dart';
import '../data/connection_options.dart';
import '../data/topic_type_config.dart';
import '../data/validation_result.dart';
import '../mqtt_client/dart_mqtt_client_internal.dart';
import '../policies/retry_policy.dart';
import '../utils/connection_options_validator.dart';
import 'command_type.dart';
import 'mqtt_command.dart';

/// Command to establish a connection to an MQTT broker.
///
/// ## Usage Example:
/// ```dart
/// final connectCommand = ConnectCommand(
///   connectionOptions: ConnectionOptions(
///     serverUri: 'tcp://broker.example.com:1883',
///     clientId: 'my-client-id',
///     username: 'user',
///     password: 'pass',
///     cleanSession: false,
///     automaticReconnect: true,
///   ),
///   retryPolicy: RetryPolicy.exponential(maxRetries: 3, baseDelayMillis: 2000),
/// );
///
/// pulseMqttKit.submitCommand(connectCommand);
/// ```
///
/// ## Connection Behavior:
///  * If already connected: command is ignored with a reason.
///  * If connection in progress: command is ignored with a reason.
///  * Otherwise: initiates a new connection attempt.
///
/// See also:
///  * [ConnectionOptions]
///  * [RetryPolicy]
///  * [DisconnectCommand]
class ConnectCommand extends MqttCommand {
  ConnectCommand({
    required this.connectionOptions,
    RetryPolicy? retryPolicy,
    int commandTimeoutMillis = 120000,
    super.dependencies,
    this.userContext,
  }) : super(
          type: CommandType.connect,
          retryPolicy: retryPolicy ?? RetryPolicy.none(),
          commandTimeoutMillis: commandTimeoutMillis,
        );

  /// Configuration for the MQTT connection.
  final ConnectionOptions connectionOptions;

  /// Optional context object passed back in callbacks.
  final Object? userContext;

  @override
  ValidationResult validate() =>
      ConnectionOptionsValidator.validate(connectionOptions);

  @override
  Future<CommandResult> execute(
    DartMqttClientInternal? mqttClient,
    Map<String, TopicTypeConfig> activeSubscriptions,
  ) async {
    if (mqttClient?.isConnected == true) {
      return Ignored(
        reason: 'Already connected to ${connectionOptions.serverUri}',
        totalTimeMillis: 0,
        data: CommandResultData(userContext: userContext, commandId: id),
      );
    } else if (mqttClient?.isConnecting == true) {
      return Ignored(
        reason: 'Connection in progress to ${connectionOptions.serverUri}',
        totalTimeMillis: 0,
        data: CommandResultData(userContext: userContext, commandId: id),
      );
    } else {
      try {
        return await mqttClient?.connect(
              connectionOptions,
              userContext: userContext,
              commandId: id,
            ) ??
            const None(totalTimeMillis: 0);
      } catch (e) {
        return Failure(
          error: e,
          data: CommandResultData(userContext: userContext, commandId: id),
          totalTimeMillis: 0,
        );
      }
    }
  }

  @override
  String getDescription() =>
      'Connect to ${connectionOptions.serverUri} with client ID ${connectionOptions.clientId}';
}
