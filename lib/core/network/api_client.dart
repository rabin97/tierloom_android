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

  Future<void> uploadBytes(
    Uri uri, {
    required String method,
    required List<int> bytes,
    Map<String, String> headers = const {},
    String? contentType,
    void Function(int sentBytes, int totalBytes)? onProgress,
  }) async {
    await uploadStream(
      uri,
      method: method,
      stream: Stream<List<int>>.value(bytes),
      contentLength: bytes.length,
      headers: headers,
      contentType: contentType,
      onProgress: onProgress,
    );
  }

  Future<void> uploadStream(
    Uri uri, {
    required String method,
    required Stream<List<int>> stream,
    required int contentLength,
    Map<String, String> headers = const {},
    String? contentType,
    void Function(int sentBytes, int totalBytes)? onProgress,
  }) async {
    final request = await _httpClient.openUrl(method.toUpperCase(), uri);
    request.contentLength = contentLength;
    final hasContentType = headers.keys.any(
      (key) => key.toLowerCase() == HttpHeaders.contentTypeHeader,
    );
    if (!hasContentType && contentType != null && contentType.isNotEmpty) {
      request.headers.contentType = ContentType.parse(contentType);
    }
    headers.forEach((key, value) {
      if (key.toLowerCase() == HttpHeaders.contentTypeHeader) {
        request.headers.contentType = ContentType.parse(value);
      } else {
        request.headers.set(key, value);
      }
    });
    await request
        .addStream(_trackUploadProgress(stream, contentLength, onProgress))
        .timeout(const Duration(minutes: 2));

    final response = await request.close().timeout(const Duration(minutes: 2));
    final rawBody = await response.transform(utf8.decoder).join();

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        rawBody.trim().isNotEmpty
            ? rawBody.trim()
            : 'Upload failed (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }
  }

  Stream<List<int>> _trackUploadProgress(
    Stream<List<int>> stream,
    int totalBytes,
    void Function(int sentBytes, int totalBytes)? onProgress,
  ) async* {
    var sentBytes = 0;
    await for (final chunk in stream) {
      sentBytes += chunk.length;
      onProgress?.call(sentBytes, totalBytes);
      yield chunk;
    }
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

    final errors = decoded['errors'];
    if (errors is Map<String, dynamic> && errors.isNotEmpty) {
      final messages = errors.entries
          .map((entry) {
            final value = entry.value;
            if (value is! String || value.trim().isEmpty) return null;
            return '${entry.key}: ${value.trim()}';
          })
          .whereType<String>()
          .toList();
      if (messages.isNotEmpty) return messages.join('\n');
    }
    if (errors is List && errors.isNotEmpty) {
      final messages = errors
          .map((entry) {
            if (entry is String && entry.trim().isNotEmpty) {
              return entry.trim();
            }
            if (entry is Map<String, dynamic>) {
              final field = entry['field'];
              final message = entry['message'];
              if (message is String && message.trim().isNotEmpty) {
                return field is String && field.trim().isNotEmpty
                    ? '${field.trim()}: ${message.trim()}'
                    : message.trim();
              }
            }
            return null;
          })
          .whereType<String>()
          .toList();
      if (messages.isNotEmpty) return messages.join('\n');
    }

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
