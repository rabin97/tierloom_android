import 'dart:async';
import 'dart:io';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/data/authenticated_api_client.dart';
import '../../auth/data/auth_session_store.dart';
import 'notification_models.dart';

abstract class NotificationRepository {
  Future<NotificationPageData> fetchNotifications();

  Future<int> fetchUnseenCount();

  Future<void> markAllSeen();

  Future<void> markAllRead();

  Future<void> markRead(String id);

  void close();
}

class NotificationApiService implements NotificationRepository {
  NotificationApiService({ApiClient? client})
    : _client = client ?? authenticatedApiClient();

  final ApiClient _client;

  @override
  void close() => _client.close();

  @override
  Future<NotificationPageData> fetchNotifications() async {
    final response = await _authorizedRequest(
      () => _client.getJson('notifications', bearerToken: _accessToken),
    );
    final payload = response['data'];
    final items = payload is List ? payload : const [];
    return NotificationPageData(
      items: items
          .whereType<Map>()
          .map(
            (item) =>
                TierloomNotification.fromJson(Map<String, dynamic>.from(item)),
          )
          .where((item) => item.id.isNotEmpty)
          .toList(growable: false),
    );
  }

  @override
  Future<int> fetchUnseenCount() async {
    final response = await _authorizedRequest(
      () => _client.getJson(
        'notifications/unread-count',
        bearerToken: _accessToken,
      ),
    );
    final payload = response['data'];
    if (payload is Map<String, dynamic>) {
      return _int(payload['count']);
    }
    return 0;
  }

  @override
  Future<void> markAllSeen() async {
    await _authorizedRequest(
      () => _client.patchJson(
        'notifications/seen-all',
        body: const {},
        bearerToken: _accessToken,
      ),
    );
  }

  @override
  Future<void> markAllRead() async {
    await _authorizedRequest(
      () => _client.patchJson(
        'notifications/read-all',
        body: const {},
        bearerToken: _accessToken,
      ),
    );
  }

  @override
  Future<void> markRead(String id) async {
    await _authorizedRequest(
      () => _client.patchJson(
        'notifications/$id/read',
        body: const {},
        bearerToken: _accessToken,
      ),
    );
  }

  String get _accessToken {
    final token = authSessionStore.accessToken;
    if (token == null || token.isEmpty) {
      throw const ApiException('Please sign in to load notifications.');
    }
    return token;
  }

  Future<Map<String, dynamic>> _authorizedRequest(
    Future<Map<String, dynamic>> Function() request,
  ) async {
    try {
      return await request();
    } on ApiException {
      rethrow;
    } on FormatException {
      throw const ApiException('The notifications response could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }
}

int _int(Object? value) {
  if (value is int) return value;
  if (value is num && value.isFinite) return value.truncate();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}
