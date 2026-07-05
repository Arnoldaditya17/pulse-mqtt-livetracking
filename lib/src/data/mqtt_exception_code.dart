/// A PulseMQTT exception that carries an MQTT protocol reason code.
///
/// The Dart `mqtt_client` does not expose numeric reason codes the way Eclipse
/// Paho does, so the internal client wraps connection/operation failures in this
/// exception type, tagging them with the appropriate [MqttExceptionCode].
class PulseMqttException implements Exception {
  PulseMqttException(this.message, {this.reasonCode = -1, this.cause});

  final String message;

  /// The numeric MQTT protocol reason code, or -1 if unknown.
  final int reasonCode;

  /// The underlying error that triggered this exception, if any.
  final Object? cause;

  @override
  String toString() {
    final base =
        'PulseMqttException(reasonCode: $reasonCode, message: $message)';
    return cause == null ? base : '$base, cause: $cause';
  }
}

/// Enumeration of MQTT exception codes for error handling and retry logic.
///
/// This enum provides a type-safe way to identify and handle specific MQTT
/// protocol errors. It maps numeric MQTT exception codes to typed constants,
/// enabling selective error handling and intelligent retry policies.
///
/// ## MQTT Protocol Reference
/// These codes align with the MQTT 3.1.1 specification:
///  * Code 5 (NOT_AUTHORIZED): Server rejected connection due to bad
///    credentials or insufficient permissions.
///  * Code 32100 (CONNECT_ALREADY_IN_PROGRESS): Client-side code indicating a
///    duplicate connection attempt.
///
/// See also:
///  * [RetryPolicy] for configuring retry behavior with exception exclusions.
enum MqttExceptionCode {
  /// Authorization failed - Invalid username, password, or insufficient
  /// permissions.
  ///
  /// **MQTT Code:** 5 (NOT_AUTHORIZED)
  reasonCodeNotAuthorized(5),

  /// Connection attempt is already in progress.
  connectAlreadyInProgress(32100),

  /// Unknown or unmapped exception code.
  unknown(-1);

  const MqttExceptionCode(this.code);

  /// The numeric MQTT protocol exception code.
  final int code;

  /// Extracts the [MqttExceptionCode] from an arbitrary error/exception.
  ///
  /// Falls back to [unknown] for anything that does not carry a recognized
  /// reason code.
  static MqttExceptionCode fromException(Object? exception) {
    final reasonCode =
        exception is PulseMqttException ? exception.reasonCode : -1;
    return MqttExceptionCode.values.firstWhere(
      (entry) => entry.code == reasonCode,
      orElse: () => MqttExceptionCode.unknown,
    );
  }
}
