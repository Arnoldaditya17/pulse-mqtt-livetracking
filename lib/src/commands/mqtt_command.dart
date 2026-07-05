import '../data/command_result.dart';
import '../data/topic_type_config.dart';
import '../data/validation_result.dart';
import '../mqtt_client/dart_mqtt_client_internal.dart';
import '../policies/retry_policy.dart';
import 'command_type.dart';

int _idCounter = 0;

/// Generates a lightweight unique id for a command instance.
String _generateId() {
  _idCounter += 1;
  return '${DateTime.now().microsecondsSinceEpoch}-$_idCounter';
}

/// Abstract base class for all MQTT commands.
///
/// Commands represent discrete MQTT operations (connect, disconnect, publish,
/// subscribe, unsubscribe) that can be queued, retried, and monitored. Each
/// command has a unique ID, retry policy, timeout, and optional dependencies.
///
/// ## Command Lifecycle:
///  1. Command is created with configuration.
///  2. Command is submitted via [PulseMqttKit.submitCommand].
///  3. Command is validated via [validate].
///  4. Command is marked as submitted via [markSubmitted].
///  5. Command is executed via [execute] (potentially multiple times on retry).
///  6. Result is reported via [MqttUpdatesListener].
///
/// See also:
///  * [ConnectCommand], [DisconnectCommand], [PublishCommand],
///    [SubscribeCommand], [UnsubscribeCommand]
///  * [RetryPolicy]
abstract class MqttCommand {
  MqttCommand({
    required this.type,
    required this.retryPolicy,
    required this.commandTimeoutMillis,
    this.dependencies = const [],
    this.metadata = const {},
    String? id,
  }) : id = id ?? _generateId();

  /// Unique identifier for this command instance.
  final String id;

  /// The type of MQTT operation.
  final CommandType type;

  /// Policy controlling retry behavior on failure.
  final RetryPolicy retryPolicy;

  /// Maximum time allowed for command execution.
  final int commandTimeoutMillis;

  /// Commands that must complete before this one.
  final List<MqttCommand> dependencies;

  /// Additional custom data associated with this command.
  final Map<String, Object?> metadata;

  int _submittedAt = 0;

  /// Marks the command as submitted and records the submission timestamp.
  void markSubmitted() {
    _submittedAt = DateTime.now().millisecondsSinceEpoch;
  }

  /// Returns the elapsed time in milliseconds since [markSubmitted].
  int getTimeSinceSubmissionMillis() {
    if (_submittedAt > 0) {
      return DateTime.now().millisecondsSinceEpoch - _submittedAt;
    }
    return 0;
  }

  /// Executes the MQTT command.
  ///
  /// Called internally by the command handler. Implementations should perform
  /// the actual MQTT operation and return an appropriate [CommandResult].
  Future<CommandResult> execute(
    DartMqttClientInternal? mqttClient,
    Map<String, TopicTypeConfig> activeSubscriptions,
  );

  /// Validates the command before execution. Invalid commands are not executed.
  ValidationResult validate() => ValidationResult.valid;

  /// Returns a human-readable description of this command.
  String getDescription() => '${type.name} command';

  @override
  String toString() => getDescription();
}
