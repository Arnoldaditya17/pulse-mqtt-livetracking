import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_mqtt/pulse_mqtt.dart';

class _B implements PulseMqttKitBridge {
  @override
  Logger? getLogger() => null;
  @override
  bool get enableJsonDeserialization => true;
  @override
  HealthMonitoringConfig? getHealthMonitoringConfig() => null;
  @override
  NetworkMonitoringConfig getNetworkConfig() => const NetworkMonitoringConfig();
}

void main() {
  test('public API surface compiles and basic behavior works', () {
    final kit = PulseMqttKit();
    kit.initialize(_B());
    expect(kit.getListenersCount(), 0);

    // Commands construct.
    final connect = ConnectCommand(
      connectionOptions: const ConnectionOptions(
        serverUri: 'tcp://broker.hivemq.com:1883',
        clientId: 'x',
      ),
      retryPolicy: RetryPolicy.exponential(
        excludedExceptionCodes: {MqttExceptionCode.reasonCodeNotAuthorized},
      ),
    );
    expect(connect.type, CommandType.connect);
    expect(connect.validate().isValid, true);

    // Validation catches a bad URI.
    final bad = ConnectCommand(
      connectionOptions:
          const ConnectionOptions(serverUri: 'http://x', clientId: 'y'),
    );
    expect(bad.validate().isInvalid, true);

    // Retry policy delays.
    final exp =
        RetryPolicy.exponential(baseDelayMillis: 1000, maxDelayMillis: 60000);
    expect(exp.getDelayMillis(1), 2000);
    expect(exp.getDelayMillis(2), 4000);
    expect(RetryPolicy.none().shouldRetry(0), false);

    // Publish validation: empty payload invalid.
    final pub = PublishCommand(
      message: ZMqttMessage(topic: 't', payload: ''),
      qos: QOSLevel.qos1,
    );
    expect(pub.validate().isInvalid, true);

    // Topic type config equality by typeLabel + qos.
    final a = TopicTypeConfig<String>(qosLevel: QOSLevel.qos0, typeLabel: 'S');
    final b = TopicTypeConfig<String>(qosLevel: QOSLevel.qos0, typeLabel: 'S');
    expect(a == b, true);
  });
}
