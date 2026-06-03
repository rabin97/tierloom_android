import 'package:flutter/foundation.dart';

class ApiConfig {
  ApiConfig._();

  static const _productionBaseUrl =
      'https://tierloom-server-812025870635.asia-south1.run.app/api/v1';

  static Uri get baseUri {
    const definedBaseUrl = String.fromEnvironment('TIERLOOM_API_BASE_URL');
    if (definedBaseUrl.isNotEmpty) {
      return Uri.parse(_withoutTrailingSlash(definedBaseUrl));
    }

    if (!kReleaseMode) {
      return Uri.parse('http://$_localApiHost:8000/api/v1');
    }

    return Uri.parse(_productionBaseUrl);
  }

  static Uri get socketBaseUri {
    final base = baseUri;
    return base.replace(path: '', query: null, fragment: null);
  }

  static String _withoutTrailingSlash(String value) =>
      value.endsWith('/') ? value.substring(0, value.length - 1) : value;

  static String get _localApiHost {
    if (kIsWeb) {
      return 'localhost';
    }

    return switch (defaultTargetPlatform) {
      TargetPlatform.android => '10.0.2.2',
      TargetPlatform.iOS ||
      TargetPlatform.macOS ||
      TargetPlatform.linux ||
      TargetPlatform.windows ||
      TargetPlatform.fuchsia => 'localhost',
    };
  }
}
