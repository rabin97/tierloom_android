class ApiConfig {
  ApiConfig._();

  static const _productionBaseUrl =
      'https://tierloom-server-812025870635.asia-south1.run.app/api/v1';

  static Uri get baseUri {
    return Uri.parse(_productionBaseUrl);
  }

  static Uri get socketBaseUri {
    final base = baseUri;
    return base.replace(path: '', query: null, fragment: null);
  }
}
