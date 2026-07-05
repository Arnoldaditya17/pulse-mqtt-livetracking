/// Sealed class representing the outcome of an MQTT command execution.
///
/// This class provides a type-safe way to handle different command outcomes,
/// enabling exhaustive `switch` handling and clear result processing.
///
/// ## Result Types:
///
/// ### Success
/// Command executed successfully. Contains optional result data, execution time,
/// metadata, and attempt number.
///
/// ### Failure
/// Command execution failed. Contains error information, execution time, attempt
/// number, and optional metadata for debugging.
///
/// ### Ignored
/// Command was not executed due to current state (e.g., already connected,
/// already disconnected). Contains the reason for ignoring and execution metadata.
///
/// ### None
/// Placeholder result when no meaningful result is available (e.g. null client).
///
/// See also:
///  * [MqttUpdatesListener]
///  * [CommandResultData]
///  * [MqttCommand]
sealed class CommandResult {
  const CommandResult();
}

/// Command executed successfully.
class Success extends CommandResult {
  const Success({
    this.data,
    required this.totalTimeMillis,
    this.metadata = const {},
    this.attempt = 1,
  });

  /// Optional result data, typically [CommandResultData].
  final Object? data;

  /// Total execution time from submission to completion.
  final int totalTimeMillis;

  /// Additional contextual information about the execution.
  final Map<String, Object?> metadata;

  /// Attempt number (1 for first try, increments with retries).
  final int attempt;

  Success copyWith({int? totalTimeMillis, int? attempt}) {
    return Success(
      data: data,
      totalTimeMillis: totalTimeMillis ?? this.totalTimeMillis,
      metadata: metadata,
      attempt: attempt ?? this.attempt,
    );
  }

  @override
  String toString() =>
      'Success(totalTimeMillis: $totalTimeMillis, attempt: $attempt)';
}

/// Command execution failed.
class Failure extends CommandResult {
  const Failure({
    this.data,
    required this.error,
    required this.totalTimeMillis,
    this.attempt = 1,
    this.metadata = const {},
  });

  /// Optional context data, typically [CommandResultData].
  final Object? data;

  /// The error that caused the failure.
  final Object error;

  /// Total time from submission to failure.
  final int totalTimeMillis;

  /// Attempt number when the failure occurred.
  final int attempt;

  /// Additional debugging information.
  final Map<String, Object?> metadata;

  Failure copyWith({int? totalTimeMillis, int? attempt}) {
    return Failure(
      data: data,
      error: error,
      totalTimeMillis: totalTimeMillis ?? this.totalTimeMillis,
      attempt: attempt ?? this.attempt,
      metadata: metadata,
    );
  }

  @override
  String toString() =>
      'Failure(error: $error, totalTimeMillis: $totalTimeMillis, attempt: $attempt)';
}

/// Command was ignored due to current state.
///
/// Examples:
///  * Attempting to connect when already connected.
///  * Attempting to disconnect when already disconnected.
///  * Attempting operations on a null/invalid client.
class Ignored extends CommandResult {
  const Ignored({
    this.data,
    required this.reason,
    required this.totalTimeMillis,
    this.metadata = const {},
    this.attempt = 1,
  });

  /// Optional context data, typically [CommandResultData].
  final Object? data;

  /// Human-readable explanation for why the command was ignored.
  final String reason;

  /// Time taken to determine the command should be ignored.
  final int totalTimeMillis;

  /// Additional contextual information.
  final Map<String, Object?> metadata;

  /// Attempt number when the command was ignored.
  final int attempt;

  Ignored copyWith({int? totalTimeMillis, int? attempt}) {
    return Ignored(
      data: data,
      reason: reason,
      totalTimeMillis: totalTimeMillis ?? this.totalTimeMillis,
      metadata: metadata,
      attempt: attempt ?? this.attempt,
    );
  }

  @override
  String toString() =>
      'Ignored(reason: $reason, totalTimeMillis: $totalTimeMillis)';
}

/// Placeholder result when no meaningful result is available.
///
/// Typically returned when the MQTT client is null or the command cannot be
/// executed.
class None extends CommandResult {
  const None({required this.totalTimeMillis});

  /// Time taken before returning the None result.
  final int totalTimeMillis;

  None copyWith({int? totalTimeMillis}) {
    return None(totalTimeMillis: totalTimeMillis ?? this.totalTimeMillis);
  }

  @override
  String toString() => 'None(totalTimeMillis: $totalTimeMillis)';
}
