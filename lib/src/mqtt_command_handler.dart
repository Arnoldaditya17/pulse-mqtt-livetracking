import 'dart:async';

import 'commands/connect_command.dart';
import 'commands/disconnect_command.dart';
import 'commands/mqtt_command.dart';
import 'commands/subscribe_command.dart';
import 'commands/unsubscribe_command.dart';
import 'data/command_result.dart';
import 'data/command_result_data.dart';
import 'data/connection_options.dart';
import 'data/topic_type_config.dart';
import 'data/validation_result.dart';
import 'mqtt_client/dart_mqtt_client_internal.dart';
import 'mqtt_updates_listener_manager.dart';
import 'network/z_network_observer.dart';
import 'policies/retry_policy.dart';
import 'pulse_mqtt_kit_bridge.dart';

/// Central orchestrator for MQTT command execution, retry logic, and
/// network-aware connection management.
///
/// This is the core command processing engine, providing command validation,
/// dependency resolution, retry orchestration, subscription tracking, network
/// awareness, auto-subscription, and graceful shutdown.
///
/// The command pipeline mirrors the Kotlin implementation:
/// ```
/// Submission → Validation → Dependency Execution → Execution → Retry → Notify
/// ```
class MqttCommandHandler {
  MqttCommandHandler(this._listenerManager, this._bridge);

  final MqttUpdatesListenerManager? _listenerManager;
  final PulseMqttKitBridge _bridge;

  /// Tracks all currently active MQTT topic subscriptions.
  final Map<String, TopicTypeConfig> _activeSubscriptions = {};

  DartMqttClientInternal? _mqttClient;
  ZNetworkObserver? _networkObserver;

  /// Initializes the MQTT client and starts network connectivity monitoring.
  void initialize() {
    _bridge.getLogger()?.info('Initializing DartMqttClientInternal');
    _mqttClient = DartMqttClientInternal(_listenerManager, _bridge);
    startNetworkMonitoring();
    _bridge.getLogger()?.info('Initialization done for DartMqttClientInternal');
  }

  /// Starts monitoring network connectivity for automatic reconnection.
  void startNetworkMonitoring() {
    if (!_bridge.getNetworkConfig().enabled) return;
    _networkObserver = ZNetworkObserver(
      onNetworkAvailable: (state) async {
        _listenerManager?.notifyInternetConnectionStatusChanged(
          isConnected: state,
        );
        if (state && await _shouldReconnectAutomatically()) {
          _bridge.getLogger()?.info(
                'Network available, attempting to reconnect, submitting command.....',
              );
          final options = getConnectionOptions();
          if (options == null) return;
          await submitCommand(
            ConnectCommand(
              connectionOptions: options,
              retryPolicy: RetryPolicy.none(),
            ),
          );
        }
      },
    );
    _networkObserver?.startObserving();
  }

  Future<bool> _shouldReconnectAutomatically() async {
    return _mqttClient?.isConnected == false &&
        _mqttClient?.isConnecting == false &&
        (await _networkObserver?.isNetworkConnected() ?? false) &&
        getConnectionOptions()?.automaticReconnect == true;
  }

  /// Submits a command for execution with full lifecycle management.
  Future<CommandResult> submitCommand(MqttCommand command) async {
    command.markSubmitted();
    _bridge.getLogger()?.info('Command submitted in handler: $command');
    _listenerManager?.notifyCommandSubmitted(command);
    return _handleCommand(command);
  }

  Future<CommandResult> _handleCommand(MqttCommand command) async {
    _bridge.getLogger()?.info('Command execution started: ${command.type}');
    try {
      // Step 1: Validate.
      final validationResult = command.validate();
      if (validationResult is Invalid) {
        final totalTime = command.getTimeSinceSubmissionMillis();
        final result = Failure(
          error: ArgumentError(
            'Command validation failed: ${validationResult.reason}',
          ),
          totalTimeMillis: totalTime,
          attempt: 1,
          data: CommandResultData(commandId: command.id),
        );
        _listenerManager?.notifyCommandResult(command, result);
        _bridge.getLogger()?.info(
              'Command validation failed: ${command.type}, Reason: ${validationResult.reason}',
            );
        return result;
      }

      // Step 2: Execute dependencies first.
      CommandResult dependentCommandResult = const None(totalTimeMillis: 0);
      for (final dependency in command.dependencies) {
        _bridge.getLogger()?.info(
              'Executing dependency: ${dependency.type} for command: ${command.type}',
            );
        final dependencyResult = await _handleCommand(dependency);
        dependentCommandResult = dependencyResult;
        if (dependencyResult is Failure) {
          final totalTime = command.getTimeSinceSubmissionMillis();
          final result = Failure(
            error:
                Exception('Dependency failed: ${dependency.getDescription()}'),
            totalTimeMillis: totalTime,
            attempt: 1,
            data: CommandResultData(commandId: dependency.id),
          );
          _listenerManager?.notifyCommandResult(command, result);
          _bridge.getLogger()?.info(
                'Dependency failed: ${dependency.type} for command: ${command.type}, not executing: ${command.type}',
              );
          break;
        }
      }

      // Step 3: Execute main command if dependencies succeeded.
      if (dependentCommandResult is! Failure) {
        final result = await _executeCommandWithRetry(command, 1);
        _listenerManager?.notifyCommandResult(command, result);
        _bridge.getLogger()?.info(
              'Command execution completed: ${command.type} and result is: $result',
            );
        return result;
      } else {
        return dependentCommandResult;
      }
    } catch (e) {
      final totalTime = command.getTimeSinceSubmissionMillis();
      final result = Failure(
        error: e,
        totalTimeMillis: totalTime,
        attempt: 1,
        data: CommandResultData(commandId: command.id),
      );
      _listenerManager?.notifyCommandResult(command, result);
      return result;
    }
  }

  CommandResult _updateCommandResultWithTimeTaken(
    MqttCommand command,
    CommandResult base,
    int attempt,
  ) {
    final total = command.getTimeSinceSubmissionMillis();
    switch (base) {
      case Success():
        return base.copyWith(totalTimeMillis: total, attempt: attempt);
      case Ignored():
        return base.copyWith(totalTimeMillis: total, attempt: attempt);
      case Failure():
        return base.copyWith(totalTimeMillis: total, attempt: attempt);
      case None():
        return base.copyWith(totalTimeMillis: total);
    }
  }

  Future<CommandResult> _executeCommandWithRetry(
    MqttCommand command,
    int attempt,
  ) async {
    try {
      final base = await command
          .execute(_mqttClient, _activeSubscriptions)
          .timeout(Duration(milliseconds: command.commandTimeoutMillis));

      switch (base) {
        case Success():
          return await _handleSuccess(command, base, attempt);
        case Ignored():
          return _updateCommandResultWithTimeTaken(command, base, attempt);
        case Failure():
          return await _handleFailure(command, base, attempt);
        case None():
          return base;
      }
    } catch (e) {
      return _updateCommandResultWithTimeTaken(
        command,
        Failure(
          error: e,
          data: CommandResultData(commandId: command.id),
          totalTimeMillis: 0,
          attempt: attempt,
        ),
        attempt,
      );
    }
  }

  Future<CommandResult> _handleSuccess(
    MqttCommand command,
    Success base,
    int attempt,
  ) async {
    if (command is SubscribeCommand) {
      command.topicConfigs.forEach((topic, config) {
        _activeSubscriptions[topic] = config;
      });
    } else if (command is UnsubscribeCommand) {
      for (final topic in command.topics) {
        _activeSubscriptions.remove(topic);
      }
    } else if (command is ConnectCommand) {
      await _handleConnectCommand(command);
    }

    return _updateCommandResultWithTimeTaken(command, base, attempt);
  }

  /// Handles auto-subscription logic after a successful connection.
  Future<void> _handleConnectCommand(ConnectCommand command) async {
    final autoConfig = command.connectionOptions.autoSubscriptionConfig;
    if (!autoConfig.enabled) return;

    final hasSubscriptions = _activeSubscriptions.isNotEmpty ||
        (autoConfig.subscriptionStore?.keys.isNotEmpty ?? false);
    if (!hasSubscriptions) return;

    // Merge runtime subscriptions with stored subscriptions (store wins).
    final result = Map<String, TopicTypeConfig>.of(_activeSubscriptions);
    final store = autoConfig.subscriptionStore;
    if (store != null) {
      result.addAll(store);
    }

    final subscribeCommand = SubscribeCommand(
      topicConfigs: result,
      commandTimeoutMillis: autoConfig.subscribeCommandTimeout,
      retryPolicy: autoConfig.subscribeCommandRetryPolicy,
    );
    await submitCommand(subscribeCommand);
  }

  Future<CommandResult> _handleFailure(
    MqttCommand command,
    Failure base,
    int attempt,
  ) async {
    _bridge.getLogger()?.info('Command failed at attempt $attempt');

    if (command.retryPolicy.shouldRetry(attempt, base.error)) {
      final delayMillis = command.retryPolicy.getDelayMillis(attempt);
      await Future<void>.delayed(Duration(milliseconds: delayMillis));
      _bridge.getLogger()?.info('Retrying command (attempt ${attempt + 1})');
      return _executeCommandWithRetry(command, attempt + 1);
    } else {
      return _updateCommandResultWithTimeTaken(command, base, attempt);
    }
  }

  bool? isConnected() => _mqttClient?.isConnected;

  bool? isConnecting() => _mqttClient?.isConnecting;

  ConnectionOptions? getConnectionOptions() => _mqttClient?.connectionOptions;

  void stopNetworkMonitoring() {
    if (!_bridge.getNetworkConfig().enabled) return;
    _networkObserver?.stopObserving();
    _networkObserver = null;
  }

  /// Performs graceful shutdown of the command handler.
  Future<void> shutdown() async {
    try {
      // Step 1: Unsubscribe from all active topics.
      if (_activeSubscriptions.isNotEmpty) {
        await submitCommand(
          UnsubscribeCommand(topics: _activeSubscriptions.keys.toList()),
        );
      }
      // Step 2: Disconnect with a 5-second quiesce.
      await submitCommand(DisconnectCommand(quiesceTimeout: 5000));
      // Step 3: Clear active subscriptions.
      _activeSubscriptions.clear();
    } catch (e) {
      _bridge.getLogger()?.error('Error during handler shutdown', e);
    } finally {
      stopNetworkMonitoring();
      _mqttClient?.dispose();
      _mqttClient = null;
    }
  }
}
