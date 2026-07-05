/// Defines the available strategies for scheduling periodic MQTT health checks.
///
/// ## Dart vs. Kotlin note
/// The Kotlin library backed these with Android's WorkManager and AlarmManager.
/// Flutter/Dart has no direct equivalent that works uniformly across platforms
/// while the app is running, so both types are implemented with a periodic
/// [Timer]. The enum is retained for API parity; the behavioural difference is
/// documented here.
enum HealthMonitoringType {
  /// Was AlarmManager on Android. Here: a periodic in-process timer.
  alarmManager,

  /// Was WorkManager on Android. Here: a periodic in-process timer.
  workManager,
}
