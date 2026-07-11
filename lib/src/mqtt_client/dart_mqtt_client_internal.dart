import 'dart:async';
import 'dart:convert';

import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

import '../data/command_result.dart';
import '../data/command_result_data.dart';
import '../data/connection_options.dart';
import '../data/mqtt_exception_code.dart';
import '../data/qos_level.dart';
import '../data/topic_type_config.dart';
import '../data/z_mqtt_message.dart';
import '../mqtt_message_type_manager.dart';
import '../mqtt_updates_listener_manager.dart';
import '../pulse_mqtt_kit_bridge.dart';
import '../topic_message.dart';

/// Internal MQTT client wrapper that handles the underlying `mqtt_client`
/// operations.
///
/// Manages connection lifecycle, topic subscriptions, message publishing, and
/// type-safe message deserialization. All operations are exposed as `Future`s
/// that resolve to a [CommandResult] — the Dart equivalent of the Kotlin
/// library's suspend functions.
///
/// ## Dart vs. Kotlin note
/// Eclipse Paho delivered success/failure through per-operation `IMqttToken`
/// action listeners. The Dart `mqtt_client` uses connection-state checks plus
/// broker-wide callbacks (`onSubscribed`/`onSubscribeFail`/`onUnsubscribed`),
/// so this wrapper bridges those into per-operation [Completer]s to preserve
/// the same result contract.
class DartMqttClientInternal {
  DartMqttClientInternal(this._listenerManager, PulseMqttKitBridge bridge)
      : _messageTypeManager = MqttMessageTypeManager(bridge);

  final MqttUpdatesListenerManager? _listenerManager;
  final MqttMessageTypeManager _messageTypeManager;

  MqttServerClient? _client;
  ConnectionOptions? connectionOptions;

  bool _connecting = false;

  StreamSubscription<List<MqttReceivedMessage<MqttMessage>>>? _updatesSub;

  // Pending operation completers, keyed by the topics they act on.
  final Map<String, Completer<CommandResult>> _pendingSubscribes = {};
  final Map<String, Completer<CommandResult>> _pendingUnsubscribes = {};

  bool get isConnected =>
      _client?.connectionStatus?.state == MqttConnectionState.connected;

  bool get isConnecting => _connecting;

  void registerTopicConfig(String topic, TopicTypeConfig config) {
    _messageTypeManager.registerType(topic, config);
  }

  void unregisterTopicConfig(String topic) {
    _messageTypeManager.unregisterType(topic);
  }

  MqttQos _toMqttQos(QOSLevel level) {
    switch (level) {
      case QOSLevel.qos0:
        return MqttQos.atMostOnce;
      case QOSLevel.qos1:
        return MqttQos.atLeastOnce;
      case QOSLevel.qos2:
        return MqttQos.exactlyOnce;
    }
  }

  /// Establishes a connection to the MQTT broker with the specified options.
  Future<CommandResult> connect(
    ConnectionOptions options, {
    Object? userContext,
    String? commandId,
  }) async {
    connectionOptions = options;

    if (_client == null) {
      _client = _buildClient(options);
      _attachCallbacks(_client!);
    }

    final completer = Completer<CommandResult>();
    _connecting = true;
    try {
      final status = await _client!.connect(options.username, options.password);
      _connecting = false;
      if (status?.state == MqttConnectionState.connected) {
        // `client.updates` is backed by mqtt_client's subscriptionsManager,
        // which only exists once connect() has run — attaching the listener
        // any earlier binds to null and incoming messages are silently lost.
        _attachUpdatesListener(_client!);
        if (!completer.isCompleted) {
          completer.complete(
            Success(
              totalTimeMillis: 0,
              data: CommandResultData(
                userContext: userContext,
                commandId: commandId,
              ),
            ),
          );
        }
      } else {
        if (!completer.isCompleted) {
          completer.complete(
            Failure(
              error: PulseMqttException(
                'Connection failed: ${status?.state}',
                reasonCode: _reasonCodeFromStatus(status),
              ),
              totalTimeMillis: 0,
              data: CommandResultData(
                userContext: userContext,
                commandId: commandId,
              ),
            ),
          );
        }
      }
    } catch (e) {
      _connecting = false;
      if (!completer.isCompleted) {
        completer.complete(
          Failure(
            error: e is PulseMqttException
                ? e
                : PulseMqttException(e.toString(), cause: e),
            totalTimeMillis: 0,
            data: CommandResultData(
                userContext: userContext, commandId: commandId),
          ),
        );
      }
    }
    return completer.future;
  }

  int _reasonCodeFromStatus(MqttClientConnectionStatus? status) {
    // Map the not-authorized return code to the shared exception code so retry
    // exclusions behave the same as on Android.
    if (status?.returnCode == MqttConnectReturnCode.notAuthorized ||
        status?.returnCode == MqttConnectReturnCode.badUsernameOrPassword) {
      return MqttExceptionCode.reasonCodeNotAuthorized.code;
    }
    return -1;
  }

  MqttServerClient _buildClient(ConnectionOptions options) {
    final uri = Uri.parse(options.serverUri);
    final client = MqttServerClient.withPort(
      uri.host,
      options.clientId,
      uri.hasPort ? uri.port : 1883,
    );

    client.keepAlivePeriod = options.keepAliveIntervalSeconds;
    client.connectTimeoutPeriod = options.connectionTimeoutSeconds * 1000;
    client.autoReconnect = options.automaticReconnect;
    client.useWebSocket = uri.scheme == 'ws' || uri.scheme == 'wss';
    client.secure = uri.scheme == 'ssl' || uri.scheme == 'wss';

    final connMessage =
        MqttConnectMessage().withClientIdentifier(options.clientId);
    if (options.cleanSession) {
      connMessage.startClean();
    }
    if (options.willTopic != null && options.willMessage != null) {
      connMessage
          .withWillTopic(options.willTopic!)
          .withWillMessage(options.willMessage!)
          .withWillQos(_toMqttQos(QOSLevel.fromValue(options.willQos)));
      if (options.willRetain) {
        connMessage.withWillRetain();
      }
    }
    client.connectionMessage = connMessage;
    return client;
  }

  void _attachCallbacks(MqttServerClient client) {
    client.onDisconnected = () {
      _listenerManager?.notifyConnectionLost(
        PulseMqttException('Connection lost'),
      );
    };

    client.onConnected = () {
      _listenerManager?.notifyConnectComplete(
          false, connectionOptions?.serverUri);
    };

    client.onAutoReconnected = () {
      // Re-attach in case mqtt_client rebuilt subscriptionsManager / updates.
      _attachUpdatesListener(client);
      _listenerManager?.notifyConnectComplete(
          true, connectionOptions?.serverUri);
    };

    client.onSubscribed = (String topic) {
      final completer = _pendingSubscribes.remove(topic);
      completer?.complete(
        Success(
          totalTimeMillis: 0,
          metadata: {
            'topics': [topic]
          },
        ),
      );
    };

    client.onSubscribeFail = (String topic) {
      final completer = _pendingSubscribes.remove(topic);
      completer?.complete(
        Failure(
          error: PulseMqttException('Subscribe failed for topic: $topic'),
          totalTimeMillis: 0,
          metadata: {
            'topics': [topic]
          },
        ),
      );
    };

    client.onUnsubscribed = (String? topic) {
      if (topic == null) return;
      final completer = _pendingUnsubscribes.remove(topic);
      completer?.complete(
        Success(
          totalTimeMillis: 0,
          metadata: {
            'topics': [topic]
          },
        ),
      );
    };

    client.pongCallback = () {
      _listenerManager?.notifyDeliveryComplete('pong');
    };
  }

  /// Attaches the incoming-message listener. Must run after a successful
  /// connect: `client.updates` is null until then. Cancels any previous
  /// subscription so repeated connects don't double-deliver.
  void _attachUpdatesListener(MqttServerClient client) {
    _updatesSub?.cancel();
    _updatesSub =
        client.updates?.listen((List<MqttReceivedMessage<MqttMessage>> events) {
      for (final event in events) {
        final topic = event.topic;
        final recMess = event.payload as MqttPublishMessage;
        final payloadString = const Utf8Decoder().convert(
          recMess.payload.message,
        );

        final TopicMessage deserialized =
            _messageTypeManager.deserializeMessage(
          topic,
          payloadString,
        );

        _listenerManager?.notifyMessageReceived(
          topic,
          payloadString,
          deserialized,
        );
      }
    });
  }

  /// Disconnects from the MQTT broker.
  Future<CommandResult> disconnect({
    required int quiesceTimeout,
    Object? userContext,
    String? commandId,
  }) async {
    try {
      if (quiesceTimeout > 0) {
        await Future<void>.delayed(Duration(milliseconds: quiesceTimeout));
      }
      _client?.disconnect();
      return Success(
        totalTimeMillis: 0,
        data: CommandResultData(userContext: userContext, commandId: commandId),
      );
    } catch (t) {
      return Failure(
        error: t is PulseMqttException
            ? t
            : PulseMqttException(t.toString(), cause: t),
        data: CommandResultData(userContext: userContext, commandId: commandId),
        totalTimeMillis: 0,
      );
    }
  }

  /// Unsubscribes from the specified MQTT topics.
  Future<CommandResult> unsubscribe(
    List<String> topics, {
    Object? userContext,
    String? commandId,
  }) async {
    try {
      final client = _client;
      if (client == null) {
        return const None(totalTimeMillis: 0);
      }
      final futures = <Future<CommandResult>>[];
      for (final topic in topics) {
        final completer = Completer<CommandResult>();
        _pendingUnsubscribes[topic] = completer;
        client.unsubscribe(topic);
        futures.add(completer.future);
      }
      // Await all unsubscribe acknowledgements.
      final results = await Future.wait(futures);
      final failure = results.whereType<Failure>().firstOrNull;
      for (final topic in topics) {
        unregisterTopicConfig(topic);
      }
      if (failure != null) {
        return Failure(
          error: failure.error,
          data: CommandResultData(
            userContext: userContext,
            commandId: commandId,
          ),
          metadata: {'topics': topics},
          totalTimeMillis: 0,
        );
      }
      return Success(
        totalTimeMillis: 0,
        data: CommandResultData(userContext: userContext, commandId: commandId),
        metadata: {'topics': topics},
      );
    } catch (t) {
      return Failure(
        error: t is PulseMqttException
            ? t
            : PulseMqttException(t.toString(), cause: t),
        data: CommandResultData(userContext: userContext, commandId: commandId),
        metadata: {'topics': topics},
        totalTimeMillis: 0,
      );
    }
  }

  /// Subscribes to multiple MQTT topics with their respective configurations.
  Future<CommandResult> subscribeToMultipleTopics(
    Map<String, TopicTypeConfig> topicConfigs, {
    Object? userContext,
    String? commandId,
  }) async {
    try {
      final client = _client;
      if (client == null) {
        return const None(totalTimeMillis: 0);
      }
      final futures = <Future<CommandResult>>[];
      topicConfigs.forEach((topic, config) {
        final completer = Completer<CommandResult>();
        _pendingSubscribes[topic] = completer;
        client.subscribe(topic, _toMqttQos(config.qosLevel));
        futures.add(completer.future);
      });

      final results = await Future.wait(futures);
      final failure = results.whereType<Failure>().firstOrNull;
      if (failure != null) {
        return Failure(
          error: failure.error,
          data: CommandResultData(
            userContext: userContext,
            commandId: commandId,
          ),
          metadata: {
            'topics': topicConfigs.keys.toList(),
            'qos': topicConfigs.values.map((c) => c.qosLevel.value).toList(),
          },
          totalTimeMillis: 0,
        );
      }

      // Register type configs for successful subscriptions.
      topicConfigs.forEach(registerTopicConfig);

      return Success(
        totalTimeMillis: 0,
        data: CommandResultData(userContext: userContext, commandId: commandId),
        metadata: {
          'topics': topicConfigs.keys.toList(),
          'qos': topicConfigs.values.map((c) => c.qosLevel.value).toList(),
        },
      );
    } catch (t) {
      return Failure(
        error: t is PulseMqttException
            ? t
            : PulseMqttException(t.toString(), cause: t),
        data: CommandResultData(userContext: userContext, commandId: commandId),
        metadata: {
          'topics': topicConfigs.keys.toList(),
          'qos': topicConfigs.values.map((c) => c.qosLevel.value).toList(),
        },
        totalTimeMillis: 0,
      );
    }
  }

  /// Publishes a message to the specified MQTT topic.
  Future<CommandResult> publish(
    ZMqttMessage message,
    QOSLevel qos, {
    Object? userContext,
    String? commandId,
  }) async {
    try {
      final client = _client;
      if (client == null) {
        return const None(totalTimeMillis: 0);
      }
      final builder = MqttClientPayloadBuilder();
      builder.addUTF8String(message.payload);
      client.publishMessage(message.topic, _toMqttQos(qos), builder.payload!);

      return Success(
        totalTimeMillis: 0,
        data: CommandResultData(userContext: userContext, commandId: commandId),
        metadata: {'topic': message.topic, 'qos': qos.value},
      );
    } catch (t) {
      return Failure(
        error: t is PulseMqttException
            ? t
            : PulseMqttException(t.toString(), cause: t),
        data: CommandResultData(userContext: userContext, commandId: commandId),
        metadata: {'topic': message.topic, 'qos': qos.value},
        totalTimeMillis: 0,
      );
    }
  }

  /// Releases resources held by this client.
  void dispose() {
    _updatesSub?.cancel();
    _updatesSub = null;
    _pendingSubscribes.clear();
    _pendingUnsubscribes.clear();
    _messageTypeManager.clear();
  }
}
