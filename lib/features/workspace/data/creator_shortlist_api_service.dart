import 'dart:async';
import 'dart:io';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/data/authenticated_api_client.dart';
import '../../auth/data/auth_session_store.dart';
import 'creator_shortlist_models.dart';

abstract class CreatorShortlistRepository {
  Future<List<CreatorShortlistSummary>> listShortlists({
    String? campaignId,
  });

  Future<CreatorShortlist> fetchShortlist(String shortlistId);

  Future<CreatorShortlist> generateShortlist({
    required String campaignId,
    int? maxResults,
  });

  Future<ShortlistEntry> updateCreatorStatus({
    required String shortlistId,
    required String entryId,
    required String shortlistStatus,
    String? notes,
  });

  Future<ShortlistShare> shareShortlist(String shortlistId);

  void close();
}

class CreatorShortlistApiService implements CreatorShortlistRepository {
  CreatorShortlistApiService({ApiClient? client})
    : _client = client ?? authenticatedApiClient();

  final ApiClient _client;

  @override
  void close() => _client.close();

  @override
  Future<List<CreatorShortlistSummary>> listShortlists({
    String? campaignId,
  }) async {
    final response = await _authorizedRequest(
      () => _client.getJsonValue(
        'shortlists',
        queryParameters: {
          if (campaignId != null && campaignId.isNotEmpty)
            'campaignId': campaignId,
        },
        bearerToken: _accessToken,
      ),
    );

    return _itemsFrom(response)
        .map(CreatorShortlistSummary.fromJson)
        .whereType<CreatorShortlistSummary>()
        .toList(growable: false);
  }

  @override
  Future<CreatorShortlist> fetchShortlist(String shortlistId) async {
    final response = await _authorizedRequest(
      () => _client.getJson(
        'shortlists/${Uri.encodeComponent(shortlistId)}',
        bearerToken: _accessToken,
      ),
    );
    final shortlist = CreatorShortlist.fromJson(response);
    if (shortlist == null) {
      throw const ApiException('The shortlist response could not be read.');
    }
    return shortlist;
  }

  @override
  Future<CreatorShortlist> generateShortlist({
    required String campaignId,
    int? maxResults,
  }) async {
    final response = await _authorizedRequest(
      () => _client.postJson(
        'shortlists/generate',
        body: {
          'campaignId': campaignId,
          if (maxResults != null) 'maxResults': maxResults,
        },
        bearerToken: _accessToken,
      ),
    );
    final shortlist = CreatorShortlist.fromJson(response);
    if (shortlist == null) {
      throw const ApiException('The generated shortlist could not be read.');
    }
    return shortlist;
  }

  @override
  Future<ShortlistEntry> updateCreatorStatus({
    required String shortlistId,
    required String entryId,
    required String shortlistStatus,
    String? notes,
  }) async {
    final response = await _authorizedRequest(
      () => _client.patchJson(
        'shortlists/${Uri.encodeComponent(shortlistId)}/entries/${Uri.encodeComponent(entryId)}',
        body: {
          'shortlistStatus': shortlistStatus,
          if (notes != null) 'notes': notes,
        },
        bearerToken: _accessToken,
      ),
    );
    final entry = ShortlistEntry.fromJson(response);
    if (entry == null) {
      throw const ApiException('The updated shortlist entry could not be read.');
    }
    return entry;
  }

  @override
  Future<ShortlistShare> shareShortlist(String shortlistId) async {
    final response = await _authorizedRequest(
      () => _client.postJson(
        'shortlists/${Uri.encodeComponent(shortlistId)}/share',
        body: const {},
        bearerToken: _accessToken,
      ),
    );
    return ShortlistShare.fromJson(response);
  }

  String get _accessToken {
    final token = authSessionStore.accessToken;
    if (token == null || token.isEmpty) {
      throw const ApiException('Please sign in to load creator shortlists.');
    }
    return token;
  }

  Future<T> _authorizedRequest<T>(Future<T> Function() request) async {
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

List<Object?> _itemsFrom(Object? value) {
  final directList = _list(value);
  if (directList != null) return directList;

  final record = _record(value);
  if (record == null) return const [];

  final data = record['data'];
  final dataList = _list(data);
  if (dataList != null) return dataList;

  final dataRecord = _record(data);
  if (dataRecord != null) {
    return _list(dataRecord['data']) ??
        _list(dataRecord['items']) ??
        _list(dataRecord['shortlists']) ??
        const [];
  }

  return _list(record['items']) ?? _list(record['shortlists']) ?? const [];
}

Map<String, Object?>? _record(Object? value) {
  if (value is Map<String, Object?>) return value;
  if (value is Map) return value.map((key, value) => MapEntry('$key', value));
  return null;
}

List<Object?>? _list(Object? value) => value is List ? value : null;
