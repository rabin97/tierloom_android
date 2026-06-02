import 'dart:io';

import 'package:flutter/foundation.dart';

class ApiConfig {
  ApiConfig._();

  static Uri get baseUri {
    const definedBaseUrl = String.fromEnvironment('TIERLOOM_API_BASE_URL');
    if (definedBaseUrl.isNotEmpty) {
      return Uri.parse(_withoutTrailingSlash(definedBaseUrl));
    }

    if (kReleaseMode) {
      return Uri.parse(
        'https://tierloom-server-812025870635.asia-south1.run.app/api/v1',
      );
    }

    final host = Platform.isAndroid ? '10.0.2.2' : 'localhost';
    return Uri.parse('http://$host:8000/api/v1');
  }

  static String _withoutTrailingSlash(String value) =>
      value.endsWith('/') ? value.substring(0, value.length - 1) : value;
}
