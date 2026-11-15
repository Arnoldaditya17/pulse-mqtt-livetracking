# Changelog

## 1.0.3

- Fix `unawaited_return_in_try_block` in command retry handling so errors from
  result handlers are caught consistently.
- Use super parameters in command constructors.

## 1.0.2

- Fix incoming messages never delivered: attach `client.updates` listener
  after a successful connect (and again on auto-reconnect). In 1.0.1 the
  listener was wired before `connect()`, when `updates` is still null, so
  `onMqttMessageReceived` never fired.
- Expand README / example docs with a complete connect → subscribe → receive
  → publish walkthrough, including HiveMQ Cloud (`ssl://`) usage.
- Add live driver tracking guide: [`example/LIVE_TRACKING.md`](example/LIVE_TRACKING.md)
  (publisher + subscriber + Google Maps glide).
- Add demo video: [`example/media/live-tracking-demo.mp4`](example/media/live-tracking-demo.mp4).

## 1.0.1

- Shorten `pubspec.yaml` description to meet pub.dev conventions (60–180 chars).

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
