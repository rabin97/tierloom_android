import 'dart:async';
import 'dart:io';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import 'auth_models.dart';

class AuthApiService {
  AuthApiService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  void close() => _client.close();

  Future<AuthSession> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.postJson(
        'auth/sign-in',
        body: {'email': email.trim().toLowerCase(), 'password': password},
      );
      final session = AuthSession.fromJson(response);
      final user = await fetchCurrentUser(session.accessToken);
      return AuthSession(
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
        user: user,
      );
    } on ApiException {
      rethrow;
    } on FormatException {
      throw const ApiException('The login response could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check that the API is running.',
      );
    }
  }

  Future<AuthSession> restoreSession(AuthSession storedSession) async {
    final refreshed = await _refresh(storedSession.refreshToken);
    final user = await fetchCurrentUser(refreshed.accessToken);
    return AuthSession(
      accessToken: refreshed.accessToken,
      refreshToken: refreshed.refreshToken,
      user: user,
    );
  }

  Future<_AuthTokens> _refresh(String refreshToken) async {
    try {
      final response = await _client.postJson(
        'auth/refresh',
        body: {'refreshToken': refreshToken},
      );
      final payload = _unwrap(response);
      return _AuthTokens(
        accessToken: _requiredString(payload, 'accessToken'),
        refreshToken: _requiredString(payload, 'refreshToken'),
      );
    } on ApiException {
      rethrow;
    } on FormatException {
      throw const ApiException(
        'The session refresh response could not be read.',
      );
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }

  Future<AuthUser> fetchCurrentUser(String accessToken) async {
    try {
      final response = await _client.getJson(
        'user/me',
        bearerToken: accessToken,
      );
      return AuthUser.fromJson(_unwrap(response));
    } on ApiException {
      rethrow;
    } on FormatException {
      throw const ApiException('The current user response could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }
}

class _AuthTokens {
  const _AuthTokens({required this.accessToken, required this.refreshToken});

  final String accessToken;
  final String refreshToken;
}

Map<String, dynamic> _unwrap(Map<String, dynamic> response) {
  final data = response['data'];
  if (data is Map<String, dynamic>) return data;
  return response;
}

String _requiredString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String && value.isNotEmpty) return value;
  throw FormatException('Missing required field "$key".');
}
