/// Data container for passing contextual information with command results.
///
/// This class carries additional metadata through the command execution
/// pipeline, enabling correlation between command submission and result
/// callbacks. It's particularly useful for tracking commands and passing
/// application-specific context through the async execution flow.
///
/// ## Usage Example:
/// ```dart
/// // Store context when submitting a command
/// final connectCommand = ConnectCommand(
///   connectionOptions: options,
///   userContext: OrderContext(orderId: 'ORDER-123', userId: 'USER-456'),
/// );
///
/// // Retrieve context in a listener
/// final resultData = result.data as CommandResultData?;
/// final orderContext = resultData?.userContext as OrderContext?;
/// ```
///
/// See also:
///  * [CommandResult]
class CommandResultData {
  CommandResultData({
    this.userContext,
    this.commandId,
  });

  /// Application-specific context object (can be any type).
  Object? userContext;

  /// Unique identifier for command tracking and correlation.
  String? commandId;
}
