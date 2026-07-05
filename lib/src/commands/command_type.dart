/// Represents the type of MQTT command being executed by the client.
///
/// Used internally for tracking command lifecycle and metrics, logging, and
/// identifying command-specific behavior and retries.
enum CommandType {
  connect,
  disconnect,
  publish,
  subscribe,
  unsubscribe,
}
