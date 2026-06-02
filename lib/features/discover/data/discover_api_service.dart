import 'dart:async';
import 'dart:io';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/data/auth_session_store.dart';
import 'discover_models.dart';

abstract class DiscoverFeedRepository {
  Future<DiscoverFeedPage> fetchFeed({String? cursor, int limit = 20});
  void close();
}

class DiscoverApiService implements DiscoverFeedRepository {
  DiscoverApiService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  @override
  void close() => _client.close();

  @override
  Future<DiscoverFeedPage> fetchFeed({String? cursor, int limit = 20}) async {
    final accessToken = authSessionStore.accessToken;
    if (accessToken == null || accessToken.isEmpty) {
      throw const ApiException('Please sign in to load Discover.');
    }

    try {
      final response = await _client.getJson(
        'discovery/feed',
        queryParameters: {
          'limit': '$limit',
          if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
        },
        bearerToken: accessToken,
      );
      return DiscoverFeedPage.fromJson(response);
    } on ApiException {
      rethrow;
    } on FormatException {
      throw const ApiException('The Discover response could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }
}
