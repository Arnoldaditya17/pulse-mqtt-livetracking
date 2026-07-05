import 'qos_level.dart';

/// A function that deserializes a decoded JSON object into a typed message [T].
typedef MessageDeserializer<T> = T Function(Object? json);

/// Configuration for type-safe MQTT topic subscription.
///
/// This class associates an MQTT topic with its expected message type, enabling
/// automatic deserialization of received messages into strongly-typed objects.
/// It also specifies the QoS level for subscription and an optional expiry.
///
/// ## Dart vs. Kotlin note
/// The Kotlin library used Gson + `Class<T>` reflection to deserialize messages.
/// Dart has no runtime reflection, so instead of a `Class<T>`, you provide a
/// [deserializer] function (usually a `fromJson` factory) plus a [typeLabel]
/// used as the type identity for equality and the topic registry. When
/// [deserializer] is null, messages arrive as plain strings.
///
/// ## Usage Example:
/// ```dart
/// class OrderUpdate {
///   OrderUpdate(this.orderId, this.status);
///   final String orderId;
///   final String status;
///   factory OrderUpdate.fromJson(Object? json) {
///     final map = json as Map<String, dynamic>;
///     return OrderUpdate(map['orderId'] as String, map['status'] as String);
///   }
/// }
///
/// final orderConfig = TopicTypeConfig<OrderUpdate>(
///   typeLabel: 'OrderUpdate',
///   deserializer: OrderUpdate.fromJson,
///   qosLevel: QOSLevel.qos1,
/// );
/// ```
///
/// See also:
///  * [QOSLevel]
///  * [SubscribeCommand]
class TopicTypeConfig<T> {
  TopicTypeConfig({
    required this.qosLevel,
    this.typeLabel,
    this.deserializer,
    this.expiryTimeStamp,
  });

  /// Identity of the expected message type, used for equality and the topic
  /// registry. Analogous to `messageType` (`Class<T>`) in the Kotlin library.
  ///
  /// If null, no type mapping exists and messages are delivered as plain strings.
  final String? typeLabel;

  /// Function that deserializes the decoded JSON payload into [T].
  ///
  /// If null, messages on this topic are delivered as plain strings.
  final MessageDeserializer<T>? deserializer;

  /// The Quality of Service level for the subscription.
  final QOSLevel qosLevel;

  /// Optional Unix timestamp when the subscription should expire.
  final int? expiryTimeStamp;

  /// Two configurations are equal if they have the same [typeLabel] and QoS
  /// level. The expiry timestamp is not considered in equality comparison,
  /// mirroring the Kotlin `equals` implementation.
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TopicTypeConfig &&
        typeLabel == other.typeLabel &&
        qosLevel == other.qosLevel;
  }

  @override
  int get hashCode {
    var result = expiryTimeStamp?.hashCode ?? 0;
    result = 31 * result + (typeLabel?.hashCode ?? 0);
    result = 31 * result + qosLevel.hashCode;
    return result;
  }
}
