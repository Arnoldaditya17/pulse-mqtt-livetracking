import '../data/connection_options.dart';
import '../data/validation_result.dart';

/// Validates [ConnectionOptions] before a connect attempt.
class ConnectionOptionsValidator {
  ConnectionOptionsValidator._();

  static const Set<String> _validSchemes = {'tcp', 'ssl', 'ws', 'wss'};
  static const int _maxClientIdLength = 65535;
  static const int _maxUsernameLength = 65535;
  static const int _maxPasswordLength = 65535;
  static const int _minTimeout = 1;
  static const int _maxTimeout = 3600;
  static const int _minKeepAlive = 0;
  static const int _maxKeepAlive = 65535;

  /// The MQTT null character that is disallowed in client IDs.
  static final String _nullChar = String.fromCharCode(0);

  static ValidationResult validate(ConnectionOptions options) {
    // Validate server URI.
    final uriResult = _validateServerUri(options.serverUri);
    if (uriResult is Invalid) return uriResult;

    if (options.clientId.length > _maxClientIdLength) {
      return const Invalid('Client ID exceeds maximum length of 65535');
    }
    if (options.clientId.contains(_nullChar)) {
      return const Invalid('Client ID contains null bytes');
    }

    // Validate credentials.
    final username = options.username;
    if (username != null && username.length > _maxUsernameLength) {
      return const Invalid('Username exceeds maximum length');
    }

    final password = options.password;
    if (password != null && password.length > _maxPasswordLength) {
      return const Invalid('Password exceeds maximum length');
    }

    // Validate timeouts.
    if (options.connectionTimeoutSeconds < _minTimeout ||
        options.connectionTimeoutSeconds > _maxTimeout) {
      return const Invalid(
        'Connection timeout must be between 1 and 3600 seconds',
      );
    }

    if (options.keepAliveIntervalSeconds < _minKeepAlive ||
        options.keepAliveIntervalSeconds > _maxKeepAlive) {
      return const Invalid(
        'Keep-alive interval must be between 0 and 65535 seconds',
      );
    }

    return ValidationResult.valid;
  }

  static ValidationResult _validateServerUri(String uri) {
    final Uri parsedUri;
    try {
      parsedUri = Uri.parse(uri);
    } on FormatException catch (e) {
      return Invalid('Invalid URI format: ${e.message}');
    }

    final scheme = parsedUri.scheme.toLowerCase();
    if (!_validSchemes.contains(scheme)) {
      return Invalid(
        'Invalid URI scheme: $scheme. Must be one of: ${_validSchemes.join(', ')}',
      );
    }

    if (parsedUri.host.isEmpty) {
      return const Invalid('URI must specify a host');
    }

    // Uri.port returns 0 when unspecified; a valid explicit port is 0..65535.
    if (parsedUri.hasPort && (parsedUri.port < 0 || parsedUri.port > 65535)) {
      return Invalid('Invalid port number: ${parsedUri.port}');
    }

    return ValidationResult.valid;
  }
}
