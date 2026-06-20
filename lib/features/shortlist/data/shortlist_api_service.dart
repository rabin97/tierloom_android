import 'dart:async';
import 'dart:io';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/data/authenticated_api_client.dart';
import '../../auth/data/auth_session_store.dart';
import 'shortlist_models.dart';

abstract class ShortlistRepository {
  Future<CreatorShortlist> generateShortlist(String campaignId);
  Future<CreatorShortlist> getShortlist(String id);
  Future<List<Map<String, dynamic>>> listShortlists({required String workspaceId, String? campaignId});
  Future<CreatorShortlistItem> updateCreatorStatus({
    required String shortlistId,
    required String entryId,
    required CreatorShortlistStatus status,
  });
  Future<String> shareShortlist(String shortlistId);
  void close();
}

class ShortlistApiService implements ShortlistRepository {
  ShortlistApiService({ApiClient? client})
    : _client = client ?? authenticatedApiClient();

  final ApiClient _client;

  @override
  void close() => _client.close();

  @override
  Future<CreatorShortlist> generateShortlist(String campaignId) async {
    final response = await _request(
      () => _client.postJson(
        'shortlists/generate',
        body: {'campaignId': campaignId},
        bearerToken: _accessToken,
      ),
    );
    return CreatorShortlist.fromJson(_unwrap(response));
  }

  @override
  Future<CreatorShortlist> getShortlist(String id) async {
    final response = await _request(
      () => _client.getJson(
        'shortlists/${Uri.encodeComponent(id)}',
        bearerToken: _accessToken,
      ),
    );
    return CreatorShortlist.fromJson(_unwrap(response));
  }

  @override
  Future<List<Map<String, dynamic>>> listShortlists({
    required String workspaceId,
    String? campaignId,
  }) async {
    final queryParams = <String, String>{
      'workspaceId': workspaceId,
      if (campaignId != null) 'campaignId': campaignId,
    };
    final queryString = Uri(queryParameters: queryParams).query;
    final response = await _request(
      () => _client.getJson(
        'shortlists?$queryString',
        bearerToken: _accessToken,
      ),
    );
    final payload = _unwrap(response);
    final list = payload['data'] ?? payload;
    if (list is List) {
      return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return [];
  }

  @override
  Future<CreatorShortlistItem> updateCreatorStatus({
    required String shortlistId,
    required String entryId,
    required CreatorShortlistStatus status,
  }) async {
    final response = await _request(
      () => _client.patchJson(
        'shortlists/${Uri.encodeComponent(shortlistId)}/entries/${Uri.encodeComponent(entryId)}',
        body: {'shortlistStatus': status.value},
        bearerToken: _accessToken,
      ),
    );
    return CreatorShortlistItem.fromApiEntry(_unwrap(response));
  }

  @override
  Future<String> shareShortlist(String shortlistId) async {
    final response = await _request(
      () => _client.postJson(
        'shortlists/${Uri.encodeComponent(shortlistId)}/share',
        body: const {},
        bearerToken: _accessToken,
      ),
    );
    final payload = _unwrap(response);
    final token = payload['shareToken'];
    if (token is String && token.isNotEmpty) {
      return token;
    }
    throw const ApiException('Could not generate share token.');
  }

  String get _accessToken {
    final token = authSessionStore.accessToken;
    if (token == null || token.isEmpty) {
      throw const ApiException('Please sign in to view shortlists.');
    }
    return token;
  }

  Map<String, dynamic> _unwrap(Map<String, dynamic> response) {
    final payload = response['data'];
    if (payload is Map<String, dynamic>) return payload;
    return response;
  }

  Future<Map<String, dynamic>> _request(
    Future<Map<String, dynamic>> Function() request,
  ) async {
    try {
      return await request();
    } on ApiException {
      rethrow;
    } on FormatException {
      throw const ApiException('The shortlist response could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }
}
