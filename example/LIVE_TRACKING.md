# Example: Live driver tracking over MQTT (publisher + subscriber)

A complete, real-world example of `pulse_mqtt` in a ride-hailing style app:

- A **driver app** streams its GPS location and **publishes** each fix to a
  topic.
- A **customer app** **subscribes** to that topic and moves a marker on a
  Google Map as locations arrive — with a smooth, Uber-style glide.

Both apps talk to the **same MQTT broker** over TLS. This doc shows how the
connection is made, how the two sides use `pulse_mqtt`, and how the map
animation is driven.

### Demo video

https://github.com/Arnoldaditya17/pulse-mqtt-livetracking/raw/main/example/media/live-tracking-demo.mp4

<video src="media/live-tracking-demo.mp4" controls width="100%"></video>

[Download / open the demo](media/live-tracking-demo.mp4)

> **Credentials:** every username/password/host in this doc is a placeholder.
> Fill in your own broker details before running.

---

## 1. The broker — HiveMQ Cloud

This example uses a free **[HiveMQ Cloud](https://www.hivemq.com/mqtt-cloud-broker/)**
serverless cluster. Any MQTT 3.1.1 broker works (Mosquitto, EMQX, self-hosted,
etc.) — HiveMQ Cloud is convenient because it's hosted, free to start, and
TLS-only.

When you create a cluster, HiveMQ gives you connection details like:

| Field              | Example value (yours will differ)            |
| ------------------ | -------------------------------------------- |
| Host               | `YOUR_CLUSTER_ID.s1.eu.hivemq.cloud`         |
| TLS MQTT port      | `8883`                                       |
| TLS WebSocket port | `8884`                                       |

You also create **access credentials** (a username + password) in the cluster's
**Access Management** tab. HiveMQ Cloud **rejects anonymous connections**, so a
username/password is required.

### Server URI

`pulse_mqtt` takes a single `serverUri`. The scheme selects the transport:

| Scheme   | Transport       | Use for                     |
| -------- | --------------- | --------------------------- |
| `tcp://` | plain TCP       | local/dev brokers, no TLS   |
| `ssl://` | TLS over TCP    | **HiveMQ Cloud (port 8883)** |
| `ws://`  | plain WebSocket | browsers / WS-only brokers  |
| `wss://` | TLS WebSocket   | HiveMQ Cloud WS (port 8884) |

HiveMQ Cloud is TLS-only, so we use **`ssl://`** on port **8883**:

```dart
const String _kBrokerHost = 'YOUR_CLUSTER_ID.s1.eu.hivemq.cloud';
const int _kBrokerTlsPort = 8883;

// ssl:// = TLS over TCP, which HiveMQ Cloud requires.
const String _kServerUri = 'ssl://$_kBrokerHost:$_kBrokerTlsPort';

const String _kMqttUsername = 'YOUR_HIVEMQ_USERNAME';
const String _kMqttPassword = 'YOUR_HIVEMQ_PASSWORD';

// Both apps must use the SAME topic.
const String _kLocationTopic = 'driver/location';
```

---

## 2. Install

```yaml
dependencies:
  pulse_mqtt: ^1.0.2
  google_maps_flutter: ^2.16.0   # for the map
  geolocator: ^13.0.1            # driver app only, for GPS
```

```bash
flutter pub get
```

Set up your Google Maps API key per the [`google_maps_flutter`](https://pub.dev/packages/google_maps_flutter) docs (Android
manifest + iOS AppDelegate). HiveMQ Cloud needs no native config — TLS is
handled by `pulse_mqtt` / `mqtt_client`.

---

## 3. The shared bridge

Both apps supply a `PulseMqttKitBridge`. For this example we keep it minimal —
no logger, no health monitoring, plain-string message delivery (each side parses
its own JSON), and network monitoring on so we get connectivity callbacks.

```dart
class _PulseBridge extends PulseMqttKitBridge {
  @override
  Logger? getLogger() => null;

  /// We parse the location JSON ourselves, so plain-string delivery is fine.
  @override
  bool get enableJsonDeserialization => false;

  @override
  HealthMonitoringConfig? getHealthMonitoringConfig() => null;

  @override
  NetworkMonitoringConfig getNetworkConfig() =>
      const NetworkMonitoringConfig(enabled: true);
}
```

---

## 4. Driver app — PUBLISH location

The driver app connects, then publishes a JSON payload for every GPS fix.

### 4.1 Connect

```dart
final PulseMqttKit _kit = PulseMqttKit();

void _connect() {
  _kit.initialize(_PulseBridge());
  _kit.addListener(this); // `this` mixes in MqttUpdatesListener

  _kit.submitCommand(
    ConnectCommand(
      connectionOptions: ConnectionOptions(
        serverUri: _kServerUri,
        clientId: 'driver-${DateTime.now().millisecondsSinceEpoch}',
        username: _kMqttUsername,
        password: _kMqttPassword,
        cleanSession: true,
        automaticReconnect: true,
        keepAliveIntervalSeconds: 30,
      ),
      retryPolicy: RetryPolicy.exponential(
        maxRetries: 3,
        baseDelayMillis: 2000,
        excludedExceptionCodes: {
          // Bad credentials will never succeed on retry — don't loop on them.
          MqttExceptionCode.reasonCodeNotAuthorized,
        },
      ),
    ),
  );
}
```

### 4.2 Publish each GPS fix

```dart
// Driver app streams GPS via geolocator; every fix is published as JSON.
_gpsSub = Geolocator.getPositionStream(
  locationSettings: const LocationSettings(
    accuracy: LocationAccuracy.high,
    distanceFilter: 5, // metres of movement between updates
  ),
).listen((position) {
  final payload = jsonEncode({
    'lat': position.latitude,
    'lng': position.longitude,
    'accuracy': position.accuracy,
    'speed': position.speed,
    'ts': position.timestamp.toIso8601String(),
  });

  _kit.submitCommand(
    PublishCommand(
      message: ZMqttMessage(topic: _kLocationTopic, payload: payload),
      qos: QOSLevel.qos0, // fire-and-forget; fine for a fast location stream
    ),
  );
});
```

QoS 0 is a good default for a high-frequency location stream: if one packet is
lost, the next fix (a second or two later) supersedes it anyway. Use QoS 1 if
you must not drop updates.

---

## 5. Customer app — SUBSCRIBE and move the marker

The customer app connects, subscribes to the topic, and updates a map marker
from each received message.

### 5.1 Connect *then* subscribe (using a dependency)

`SubscribeCommand` lists the `ConnectCommand` in its `dependencies`, so the kit
runs the connect first and only subscribes if it succeeds. You submit just the
subscribe:

```dart
void _connect() {
  _kit.initialize(_PulseBridge());
  _kit.addListener(this);

  final connect = ConnectCommand(
    connectionOptions: ConnectionOptions(
      serverUri: _kServerUri,
      clientId: 'customer-${DateTime.now().millisecondsSinceEpoch}',
      username: _kMqttUsername,
      password: _kMqttPassword,
      cleanSession: true,
      automaticReconnect: true,
      keepAliveIntervalSeconds: 30,
    ),
    retryPolicy: RetryPolicy.exponential(
      maxRetries: 3,
      baseDelayMillis: 2000,
      excludedExceptionCodes: {
        MqttExceptionCode.reasonCodeNotAuthorized,
      },
    ),
  );

  final subscribe = SubscribeCommand(
    topicConfigs: {
      _kLocationTopic: TopicTypeConfig<String>(qosLevel: QOSLevel.qos0),
    },
    dependencies: [connect], // connect runs first; subscribe waits for success
  );

  _kit.submitCommand(subscribe);
}
```

### 5.2 Receive messages

Mix in `MqttUpdatesListener` and override `onMqttMessageReceived`. Since the
bridge has `enableJsonDeserialization = false`, the payload arrives as a plain
string that we decode ourselves:

```dart
@override
void onMqttMessageReceived(
  String? topic,
  String? payload, [
  TopicMessage? topicMessage,
]) {
  if (payload == null) return;
  final map = jsonDecode(payload) as Map<String, dynamic>;
  final lat = (map['lat'] as num).toDouble();
  final lng = (map['lng'] as num).toDouble();
  _onNewLocation(LatLng(lat, lng)); // hand off to the map animation
}
```

Other lifecycle callbacks worth handling (all optional — defaults are no-ops):

```dart
@override
void onMqttConnectComplete(bool reconnect, String? serverUri) { /* Connected */ }

@override
void onMqttConnectionLost(Object? cause) { /* show 'reconnecting…' */ }

@override
void onCommandFailure(MqttCommand command, Failure result) { /* surface error */ }

@override
void onInternetConnectionStatusChanged({required bool isConnected}) { /* … */ }
```

---

## 6. Smooth marker movement (the Uber effect)

Locations arrive every few seconds. If you snap the marker straight to each one,
it teleports. Two techniques make it glide like Uber — both live entirely in the
**customer app UI** and are independent of `pulse_mqtt`:

### a) Interpolate between updates

Drive a Flutter `AnimationController` and, on every frame, interpolate the marker
from its previous position to the newly received one. Pace the animation to the
real gap between messages so the marker keeps moving right up until the next one
arrives.

```dart
void _onTick() {
  final t = _moveController.value; // 0 → 1 across the interval
  _renderPosition = LatLng(
    _from.latitude + (_to.latitude - _from.latitude) * t,
    _from.longitude + (_to.longitude - _from.longitude) * t,
  );
  _pushLayers(); // redraw the marker at the interpolated point
}
```

Each new message re-targets the tween *from wherever the marker currently is*
(even mid-glide), so motion is continuous with no jump.

### b) Snap to roads (optional)

Raw GPS points connected by straight lines can cut across buildings or water.
Real ride apps run **map matching** — snapping points onto the road network.
Google's **Roads API** (`snapToRoads` with `interpolate=true`) returns points
that follow the road's curve between two fixes; glide the marker through those.
Fall back to the raw point if the call fails, so it degrades gracefully.

### Avoiding map flicker (important)

Calling `setState` ~60×/second rebuilds the whole `GoogleMap` and re-diffs every
marker and polyline each frame — which makes static polylines flicker. Instead:

1. Keep the markers/polylines in a `ValueNotifier<_MapLayers>` and wrap **only**
   the `GoogleMap` in a `ValueListenableBuilder`, so per-frame updates rebuild
   just the map, not the widget tree.
2. Build the route **Polyline objects once per new location** (not per frame)
   and cache them. Reusing the same instances across frames lets Google Maps
   see them as unchanged and leave them alone.

```dart
final ValueNotifier<_MapLayers> _layers =
    ValueNotifier(const _MapLayers(markers: {}, polylines: {}));

// In build():
ValueListenableBuilder<_MapLayers>(
  valueListenable: _layers,
  builder: (context, layers, _) => GoogleMap(
    initialCameraPosition: _initialCamera,
    onMapCreated: (c) => _mapController = c,
    markers: layers.markers,
    polylines: layers.polylines,
  ),
);

class _MapLayers {
  const _MapLayers({required this.markers, required this.polylines});
  final Set<Marker> markers;
  final Set<Polyline> polylines;
}
```

---

## 7. Clean up

Remove the listener and shut the kit down when the screen is disposed:

```dart
@override
void dispose() {
  _gpsSub?.cancel();          // driver app
  _moveController.dispose();  // customer app
  _layers.dispose();          // customer app
  _kit.removeListener(this);
  _kit.shutDown();            // unsubscribes, disconnects, stops monitoring
  super.dispose();
}
```

---

## 8. End-to-end test

1. Run the **driver app** on one device and grant location permission — it
   publishes GPS fixes to `driver/location`.
2. Run the **customer app** on another device. Its status should go
   **Connected → Subscribed**, then the marker appears and follows the driver.

To test the customer app *without* the driver, have it publish a message to
the same topic it's subscribed to — it will receive its own message back and
move the marker. That round-trip confirms connect + subscribe + publish +
receive all work.

---

## 9. Troubleshooting

| Symptom                               | Likely cause / fix                                                             |
| ------------------------------------- | ------------------------------------------------------------------------------ |
| `not authorized` on connect           | Wrong username/password, or broker rejects anonymous — set real credentials.   |
| Connects but **no messages received** | Ensure both sides use the **exact same topic**; check the subscribe succeeded. |
| Blank/grey map                        | Google Maps API key missing/unrestricted for the platform, or SDK not enabled. |
| Marker teleports instead of gliding   | You're snapping to each fix — add the interpolation from §6a.                  |
| Polyline flickers                     | You're rebuilding the map per frame — use the `ValueNotifier` pattern in §6.   |
| Uses `ssl://` but connection times out | Confirm the TLS port (8883 on HiveMQ Cloud) and that the host is reachable.   |
