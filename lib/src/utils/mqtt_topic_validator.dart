import '../data/validation_result.dart';

/// Validates MQTT topic strings for publish and subscribe operations.
class MqttTopicValidator {
  MqttTopicValidator._();

  static const int _maxTopicLength = 65535;

  static final String _nullChar = String.fromCharCode(0);
  static final List<String> _invalidPublishChars = ['#', '+', _nullChar];
  static final List<String> _invalidSubscribeSingleLevel = [_nullChar];

  static ValidationResult validatePublishTopics(List<String> topics) {
    if (topics.isEmpty) {
      return const Invalid('Topic list cannot be empty');
    }
    for (final topic in topics) {
      if (topic.isEmpty) {
        return const Invalid('Topic cannot be empty');
      }
      if (topic.length > _maxTopicLength) {
        return Invalid("Topic '$topic' exceeds maximum length");
      }
      if (_invalidPublishChars.any(topic.contains)) {
        return Invalid(
            "Topic '$topic' contains invalid characters for publish");
      }
      if (topic.startsWith(r'$')) {
        return Invalid("Topic '$topic': System topics not allowed");
      }
      if (topic.contains('//')) {
        return Invalid("Topic '$topic':  contains empty levels");
      }
      // Matches the Kotlin behaviour: the first valid topic short-circuits.
      return ValidationResult.valid;
    }
    return ValidationResult.valid;
  }

  static ValidationResult validateSubscribeTopics(List<String> topics) {
    if (topics.isEmpty) {
      return const Invalid('Topic list cannot be empty');
    }
    for (final topic in topics) {
      if (topic.isEmpty) {
        return const Invalid('Topic cannot be empty');
      }
      if (topic.length > _maxTopicLength) {
        return Invalid("Topic '$topic' exceeds maximum length");
      }
      if (_invalidSubscribeSingleLevel.any(topic.contains)) {
        return Invalid("Topic '$topic' contains invalid characters");
      }
      if (topic.contains('#') && !topic.endsWith('#')) {
        return Invalid(
          "Topic '$topic': Multi-level wildcard '#' must be last character",
        );
      }
      if (topic.contains('#') && topic.indexOf('#') != topic.lastIndexOf('#')) {
        return Invalid(
          "Topic '$topic': Only one multi-level wildcard '#' allowed",
        );
      }
      if (topic.startsWith(r'$')) {
        return Invalid("Topic '$topic': System topics not allowed");
      }
    }
    return ValidationResult.valid;
  }
}
