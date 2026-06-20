import 'dart:async';
import 'dart:io';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/data/authenticated_api_client.dart';
import '../../auth/data/auth_session_store.dart';
import 'search_models.dart';

abstract class GlobalSearchRepository {
  Future<GlobalSearchPage> search({
    required String query,
    GlobalSearchType type = GlobalSearchType.posts,
    int page = 1,
    int limit = 20,
  });

  void close();
}

class GlobalSearchApiService implements GlobalSearchRepository {
  GlobalSearchApiService({ApiClient? client})
    : _client = client ?? authenticatedApiClient();

  final ApiClient _client;

  @override
  void close() => _client.close();

  @override
  Future<GlobalSearchPage> search({
    required String query,
    GlobalSearchType type = GlobalSearchType.posts,
    int page = 1,
    int limit = 20,
  }) async {
    final accessToken = authSessionStore.accessToken;
    if (accessToken == null || accessToken.isEmpty) {
      throw const ApiException('Please sign in to search Tierloom.');
    }

    try {
      final response = await _client.getJson(
        'search',
        queryParameters: {
          'q': query,
          'type': type.apiValue,
          'page': '$page',
          'limit': '$limit',
        },
        bearerToken: accessToken,
      );
      return GlobalSearchPage.fromJson(response);
    } on ApiException {
      rethrow;
    } on FormatException {
      throw const ApiException('The search response could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }
}
