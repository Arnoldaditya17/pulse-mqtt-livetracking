/// Sealed class representing the result of message deserialization.
sealed class TopicMessage {
  const TopicMessage();
}

/// Successfully deserialized message with typed data.
class Deserialized<T> extends TopicMessage {
  const Deserialized(this.data);

  final T data;

  @override
  String toString() => 'Deserialized(data: $data)';
}

/// Plain string message when no type mapping exists for the topic.
class Plain extends TopicMessage {
  const Plain(this.message);

  final String message;

  @override
  String toString() => 'Plain(message: $message)';
}

/// Deserialization failed with an error.
class TopicMessageError extends TopicMessage {
  const TopicMessageError(this.message, this.error);

  final String message;
  final Object error;

  @override
  String toString() => 'TopicMessageError(message: $message, error: $error)';
}
