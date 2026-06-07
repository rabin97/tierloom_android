import 'package:flutter/foundation.dart';

class ApiConfig {
  ApiConfig._();

  static const _productionBaseUrl =
      'https://tierloom-server-812025870635.asia-south1.run.app/api/v1';
  static const _apiBaseUrlOverride = String.fromEnvironment(
    'TIERLOOM_API_BASE_URL',
    defaultValue: '',
  );
  static const _localApiBaseUrlOverride = String.fromEnvironment(
    'TIERLOOM_LOCAL_API_BASE_URL',
    defaultValue: '',
  );
  static const _useLocalApi = bool.fromEnvironment('TIERLOOM_USE_LOCAL_API');
  static const _localApiPort = int.fromEnvironment(
    'TIERLOOM_LOCAL_API_PORT',
    defaultValue: 8000,
  );

  static Uri get baseUri {
    return Uri.parse(_resolvedBaseUrl);
  }

  static Uri get socketBaseUri {
    final base = baseUri;
    return base.replace(path: '', query: null, fragment: null);
  }

  static String get _resolvedBaseUrl {
    final explicitOverride = _apiBaseUrlOverride.trim();
    if (explicitOverride.isNotEmpty) return _normalizeBaseUrl(explicitOverride);

    if (_useLocalApi) {
      final localOverride = _localApiBaseUrlOverride.trim();
      if (localOverride.isNotEmpty) return _normalizeBaseUrl(localOverride);
      return _defaultLocalBaseUrl;
    }

    // return _productionBaseUrl;
    return _defaultLocalBaseUrl;
  }

  static String get _defaultLocalBaseUrl {
    final host = defaultTargetPlatform == TargetPlatform.android
        ? '10.0.2.2'
        : 'localhost';
    return 'http://$host:$_localApiPort/api/v1';
  }

  static String _normalizeBaseUrl(String value) {
    return value.replaceFirst(RegExp(r'/+$'), '');
  }
}
