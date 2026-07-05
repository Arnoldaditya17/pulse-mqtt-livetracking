import '../data/command_result.dart';
import '../data/command_result_data.dart';
import '../data/topic_type_config.dart';
import '../mqtt_client/dart_mqtt_client_internal.dart';
import '../policies/retry_policy.dart';
import 'command_type.dart';
import 'mqtt_command.dart';

/// Command to disconnect from the MQTT broker.
///
/// Gracefully disconnects from the broker, allowing pending operations to
/// complete within the specified [quiesceTimeout] before closing the
/// connection.
///
/// ## Disconnection Behavior:
///  * If not connected: command is ignored with a reason.
///  * If connected or connecting: attempts graceful disconnection.
///
/// See also:
///  * [ConnectCommand]
///  * [RetryPolicy]
class DisconnectCommand extends MqttCommand {
  DisconnectCommand({
    RetryPolicy? retryPolicy,
    int commandTimeoutMillis = 60000,
    this.quiesceTimeout = 0,
    this.userContext,
    List<MqttCommand> dependencies = const [],
  }) : super(
          type: CommandType.disconnect,
          retryPolicy: retryPolicy ?? RetryPolicy.none(),
          commandTimeoutMillis: commandTimeoutMillis,
          dependencies: dependencies,
        );

  /// Time in milliseconds to wait for pending operations before disconnecting.
  final int quiesceTimeout;

  /// Optional context object passed back in callbacks.
  final Object? userContext;

  @override
  Future<CommandResult> execute(
    DartMqttClientInternal? mqttClient,
    Map<String, TopicTypeConfig> activeSubscriptions,
  ) async {
    if (mqttClient?.isConnected == false) {
      return Ignored(
        reason: 'Client is not connected',
        totalTimeMillis: 0,
        data: CommandResultData(userContext: userContext, commandId: id),
      );
    } else {
      try {
        return await mqttClient?.disconnect(
              quiesceTimeout: quiesceTimeout,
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
}
