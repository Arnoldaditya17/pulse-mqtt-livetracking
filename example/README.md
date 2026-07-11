# pulse_mqtt example

## Demo video

Live driver tracking (customer map following driver over MQTT):

https://github.com/Arnoldaditya17/pulse-mqtt-livetracking/raw/main/example/media/live-tracking-demo.mp4

<video src="media/live-tracking-demo.mp4" controls width="100%"></video>

[Watch / download](media/live-tracking-demo.mp4)

## Guides

| Doc | What it covers |
| --- | -------------- |
| **[LIVE_TRACKING.md](LIVE_TRACKING.md)** | Full ride-hailing style flow: driver publishes GPS → customer subscribes → map marker glide (HiveMQ Cloud + TLS) |
| [`lib/main.dart`](lib/main.dart) | Interactive UI: Connect / Subscribe / Publish buttons |

## Quick run (UI demo)

```bash
cd example
flutter pub get
flutter run
```

1. Enter broker URI (default: `tcp://broker.hivemq.com:1883`)
2. Tap **Connect**
3. Enter a topic and tap **Subscribe**
4. Publish a payload — you should see it via `onMqttMessageReceived`

For HiveMQ Cloud / live tracking, read **[LIVE_TRACKING.md](LIVE_TRACKING.md)**.
