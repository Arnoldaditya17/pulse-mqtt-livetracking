/// Result of validating a command or its parameters before execution.
///
/// Mirrors the sealed `ValidationResult` from the Kotlin library.
sealed class ValidationResult {
  const ValidationResult();

  /// Validation passed.
  static const ValidationResult valid = Valid._();

  bool get isValid => this is Valid;
  bool get isInvalid => this is Invalid;
}

/// Validation succeeded.
class Valid extends ValidationResult {
  const Valid._();
}

/// Validation failed with a human-readable [reason].
class Invalid extends ValidationResult {
  const Invalid(this.reason);

  final String reason;

  @override
  String toString() => 'Invalid(reason: $reason)';
}
