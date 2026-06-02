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
      return AuthSession.fromJson(response);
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
}
