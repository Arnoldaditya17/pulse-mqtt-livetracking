# Changelog

## 1.0.0

- Initial release: pure-Dart/Flutter port of Zomato's `pulse-droid` MQTT library.
- Command-based API: `ConnectCommand`, `DisconnectCommand`, `SubscribeCommand`,
  `UnsubscribeCommand`, `PublishCommand`, with command dependencies.
- Retry policies: `RetryPolicy.none()`, `.sequential()`, `.exponential()`,
  `.jitter()`, with MQTT exception-code exclusions.
- Auto-subscription on reconnect via `AutoSubscriptionConfig`.
- Type-safe message deserialization via `TopicTypeConfig` deserializers.
- Health monitoring (timer-based) and network monitoring
  (`connectivity_plus`).
- Listener/bridge architecture mirroring the Kotlin API.
