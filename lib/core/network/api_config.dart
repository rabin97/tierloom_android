import 'package:flutter/foundation.dart';

class ApiConfig {
  ApiConfig._();

  static Uri get baseUri {
    const productionBaseUrl =
        'https://tierloom-server-812025870635.asia-south1.run.app/api/v1';
    // const definedBaseUrl = String.fromEnvironment('TIERLOOM_API_BASE_URL');
    // if (definedBaseUrl.isNotEmpty) {
    //   return Uri.parse(_withoutTrailingSlash(definedBaseUrl));
    // }
    //
    // const useLocalApi = bool.fromEnvironment('TIERLOOM_USE_LOCAL_API');
    // if (useLocalApi && !kReleaseMode) {
    //
    //   return Uri.parse('http://10.0.2.2:8000/api/v1');
    // }

    return Uri.parse(productionBaseUrl);
  }

  static String _withoutTrailingSlash(String value) =>
      value.endsWith('/') ? value.substring(0, value.length - 1) : value;
}
