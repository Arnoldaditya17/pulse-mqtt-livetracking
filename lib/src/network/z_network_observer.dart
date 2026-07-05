import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Observes network connectivity changes and notifies via callback.
///
/// The Dart equivalent of the Android `ZNetworkObserver`. Uses
/// `connectivity_plus` in place of `ConnectivityManager`. As on Android, status
/// changes are debounced and only forwarded when the connected state actually
/// changes.
class ZNetworkObserver {
  ZNetworkObserver({required this.onNetworkAvailable});

  /// Invoked with the new connected state whenever connectivity changes.
  final void Function(bool state) onNetworkAvailable;

  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Timer? _debounce;

  bool? _lastKnownConnected;

  static bool _resultsConnected(List<ConnectivityResult> results) {
    return results.any((r) => r != ConnectivityResult.none);
  }

  /// Whether the network is currently connected.
  Future<bool> isNetworkConnected() async {
    final results = await _connectivity.checkConnectivity();
    return _resultsConnected(results);
  }

  /// Starts observing network connectivity changes.
  void startObserving() {
    _subscription =
        _connectivity.onConnectivityChanged.listen((results) {
      _checkStatusAndNotifyIfNeeded(results);
    });
  }

  void _checkStatusAndNotifyIfNeeded(List<ConnectivityResult> results) {
    // Debounce by ~1s, mirroring the Android observer's postDelayed(1000).
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 1), () {
      final currentStatus = _resultsConnected(results);
      if (_lastKnownConnected != currentStatus) {
        _lastKnownConnected = currentStatus;
        onNetworkAvailable(currentStatus);
      }
    });
  }

  /// Stops observing network connectivity changes.
  void stopObserving() {
    _lastKnownConnected = null;
    _debounce?.cancel();
    _debounce = null;
    _subscription?.cancel();
    _subscription = null;
  }
}
