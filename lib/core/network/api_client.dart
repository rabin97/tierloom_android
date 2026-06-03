import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'api_config.dart';
import 'api_exception.dart';

class ApiClient {
  ApiClient({HttpClient? httpClient, Uri? baseUri})
    : _httpClient = httpClient ?? HttpClient(),
      _baseUri = baseUri ?? ApiConfig.baseUri;

  final HttpClient _httpClient;
  final Uri _baseUri;

  void close() => _httpClient.close();

  Future<Map<String, dynamic>> postJson(
    String path, {
    required Map<String, dynamic> body,
    Map<String, String?> queryParameters = const {},
    String? bearerToken,
  }) async {
    final request = await _httpClient.postUrl(
      _resolve(path, queryParameters: queryParameters),
    );
    request.headers.contentType = ContentType.json;
    request.headers.set(HttpHeaders.acceptHeader, ContentType.json.mimeType);
    request.headers.set(HttpHeaders.userAgentHeader, 'TierloomAndroid/1.0');
    if (bearerToken != null && bearerToken.isNotEmpty) {
      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer $bearerToken',
      );
    }
    request.write(jsonEncode(body));

    return _readJsonResponse(request);
  }

  Future<Map<String, dynamic>> patchJson(
    String path, {
    required Map<String, dynamic> body,
    String? bearerToken,
  }) async {
    final request = await _httpClient.patchUrl(_resolve(path));
    request.headers.contentType = ContentType.json;
    request.headers.set(HttpHeaders.acceptHeader, ContentType.json.mimeType);
    request.headers.set(HttpHeaders.userAgentHeader, 'TierloomAndroid/1.0');
    if (bearerToken != null && bearerToken.isNotEmpty) {
      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer $bearerToken',
      );
    }
    request.write(jsonEncode(body));

    return _readJsonResponse(request);
  }

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String?> queryParameters = const {},
    String? bearerToken,
  }) async {
    final request = await _httpClient.getUrl(
      _resolve(path, queryParameters: queryParameters),
    );
    request.headers.set(HttpHeaders.acceptHeader, ContentType.json.mimeType);
    request.headers.set(HttpHeaders.userAgentHeader, 'TierloomAndroid/1.0');
    if (bearerToken != null && bearerToken.isNotEmpty) {
      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer $bearerToken',
      );
    }

    return _readJsonResponse(request);
  }

  Future<Object?> getJsonValue(
    String path, {
    Map<String, String?> queryParameters = const {},
    String? bearerToken,
  }) async {
    final request = await _httpClient.getUrl(
      _resolve(path, queryParameters: queryParameters),
    );
    request.headers.set(HttpHeaders.acceptHeader, ContentType.json.mimeType);
    request.headers.set(HttpHeaders.userAgentHeader, 'TierloomAndroid/1.0');
    if (bearerToken != null && bearerToken.isNotEmpty) {
      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer $bearerToken',
      );
    }

    return _readJsonValueResponse(request);
  }

  Future<Map<String, dynamic>> deleteJson(
    String path, {
    String? bearerToken,
  }) async {
    final request = await _httpClient.deleteUrl(_resolve(path));
    request.headers.set(HttpHeaders.acceptHeader, ContentType.json.mimeType);
    request.headers.set(HttpHeaders.userAgentHeader, 'TierloomAndroid/1.0');
    if (bearerToken != null && bearerToken.isNotEmpty) {
      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer $bearerToken',
      );
    }

    return _readJsonResponse(request);
  }

  Future<Map<String, dynamic>> _readJsonResponse(
    HttpClientRequest request,
  ) async {
    final decoded = await _readJsonValueResponse(request);

    if (decoded == null) return <String, dynamic>{};
    if (decoded is Map<String, dynamic>) return decoded;
    throw const ApiException('The server returned an unexpected response.');
  }

  Future<Object?> _readJsonValueResponse(HttpClientRequest request) async {
    final response = await request.close().timeout(const Duration(seconds: 30));
    final rawBody = await response.transform(utf8.decoder).join();

    Object? decoded;
    if (rawBody.isNotEmpty) {
      try {
        decoded = jsonDecode(rawBody);
      } on FormatException {
        throw ApiException(
          'The server returned an invalid response.',
          statusCode: response.statusCode,
        );
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        _errorMessage(decoded) ?? 'Request failed (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }

    return decoded;
  }

  Uri _resolve(String path, {Map<String, String?> queryParameters = const {}}) {
    final normalizedPath = path.startsWith('/') ? path.substring(1) : path;
    final base = _baseUri.toString();
    final uri = Uri.parse('$base/$normalizedPath');
    final cleanQuery = {
      for (final entry in queryParameters.entries)
        if (entry.value != null && entry.value!.isNotEmpty)
          entry.key: entry.value!,
    };
    return cleanQuery.isEmpty ? uri : uri.replace(queryParameters: cleanQuery);
  }

  String? _errorMessage(Object? decoded) {
    if (decoded is! Map<String, dynamic>) return null;

    final message = decoded['message'];
    if (message is String && message.trim().isNotEmpty) return message;
    if (message is List && message.isNotEmpty) {
      final first = message.first;
      if (first is String && first.trim().isNotEmpty) return first;
    }

    final error = decoded['error'];
    if (error is String && error.trim().isNotEmpty) return error;
    return null;
  }
}
