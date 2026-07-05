import 'dart:async';

import 'health_monitoring_config.dart';
import 'health_monitoring_strategy.dart';

/// Health monitoring strategy using a periodic [Timer].
///
/// ## Dart vs. Kotlin note
/// The Kotlin library offered two strategies — WorkManager and AlarmManager —
/// both of which are Android background-scheduling mechanisms. Flutter has no
/// portable in-app equivalent, so both [HealthMonitoringType]s map to this
/// single timer-based provider, which runs while the app process is alive.
///
/// For true background execution when the app is killed, integrate a plugin
/// like `workmanager` or `flutter_background_service` and drive
/// [HealthMonitoringConfig.healthCheck] from there — the kit's health check is
/// intentionally exposed as a plain callback for that reason.
class TimerMonitoringProvider extends HealthMonitoringStrategy {
  TimerMonitoringProvider(super.config, super.healthCheck);

  Timer? _timer;

  @override
  void start() {
    stop();
    _timer = Timer.periodic(
      Duration(seconds: config.monitoringFreqSeconds),
      (_) => healthCheck(),
    );
  }

  @override
  void stop() {
    _timer?.cancel();
    _timer = null;
  }
}
