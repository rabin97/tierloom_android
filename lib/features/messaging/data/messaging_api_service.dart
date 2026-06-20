import 'dart:async';
import 'dart:io';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/data/authenticated_api_client.dart';
import '../../auth/data/auth_session_store.dart';
import 'messaging_models.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Abstract repository interface
// ─────────────────────────────────────────────────────────────────────────────

abstract class MessagingRepository {
  /// Returns all conversations for the current user, sorted by last activity.
  Future<List<Conversation>> fetchConversations();

  /// Returns paginated messages for a conversation (newest first).
  /// Pass [cursor] to load older messages beyond the first page.
  Future<MessagePage> fetchMessages(
    String conversationId, {
    int limit = 50,
    String? cursor,
  });

  /// Sends a text message. Returns the confirmed message from the server.
  Future<ChatMessage> sendMessage(
    String conversationId,
    String content, {
    List<String> mediaUrls = const [],
  });

  /// Marks all messages in [conversationId] as read for the current user.
  Future<void> markConversationRead(String conversationId);

  /// Archives or unarchives a conversation for the current user.
  Future<void> setArchived(String conversationId, {required bool archived});

  /// Mutes or unmutes a conversation for the current user.
  Future<void> setMuted(String conversationId, {required bool muted});

  void close();
}

// ─────────────────────────────────────────────────────────────────────────────
// Live implementation
// ─────────────────────────────────────────────────────────────────────────────

class MessagingApiService implements MessagingRepository {
  MessagingApiService({ApiClient? client})
    : _client = client ?? authenticatedApiClient();

  final ApiClient _client;

  @override
  void close() => _client.close();

  // ── Conversations ──────────────────────────────────────────────────────────

  @override
  Future<List<Conversation>> fetchConversations() async {
    final response = await _authorized(
      () => _client.getJsonValue('conversations', bearerToken: _token),
    );

    final payload = _unwrapData(response);
    if (payload is! List) return const [];

    return payload
        .whereType<Map>()
        .map((item) => Conversation.fromJson(Map<String, dynamic>.from(item)))
        .where((c) => c.id.isNotEmpty)
        .toList(growable: false);
  }

  // ── Messages ───────────────────────────────────────────────────────────────

  @override
  Future<MessagePage> fetchMessages(
    String conversationId, {
    int limit = 50,
    String? cursor,
  }) async {
    final response = await _authorized(
      () => _client.getJsonValue(
        'conversations/$conversationId/messages',
        queryParameters: {
          'limit': limit.toString(),
          if (cursor != null) 'cursor': cursor,
        },
        bearerToken: _token,
      ),
    );

    final payload = _unwrapData(response);
    final rawList = payload is List ? payload : const [];

    final messages = rawList
        .whereType<Map>()
        .map((item) => ChatMessage.fromJson(Map<String, dynamic>.from(item)))
        .where((m) => m.id.isNotEmpty && !m.isDeleted)
        .toList(growable: false);

    // Server returns messages newest-first; the last item is the oldest.
    // Use its id as the cursor for the next page.
    final nextCursor = messages.length >= limit ? messages.last.id : null;

    return MessagePage(messages: messages, nextCursor: nextCursor);
  }

  @override
  Future<ChatMessage> sendMessage(
    String conversationId,
    String content, {
    List<String> mediaUrls = const [],
  }) async {
    final response = await _authorized(
      () => _client.postJson(
        'conversations/$conversationId/messages',
        body: {
          'content': content,
          if (mediaUrls.isNotEmpty) 'mediaUrls': mediaUrls,
        },
        bearerToken: _token,
      ),
    );

    final payload = _unwrapData(response);
    if (payload is Map<String, dynamic>) {
      return ChatMessage.fromJson(payload);
    }
    if (response.containsKey('id')) {
      return ChatMessage.fromJson(response);
    }
    throw const ApiException('Failed to send message.');
  }

  // ── Conversation state ─────────────────────────────────────────────────────

  @override
  Future<void> markConversationRead(String conversationId) async {
    await _authorized(
      () => _client.patchJson(
        'conversations/$conversationId/read',
        body: const {},
        bearerToken: _token,
      ),
    );
  }

  @override
  Future<void> setArchived(
    String conversationId, {
    required bool archived,
  }) async {
    await _authorized(
      () => _client.patchJson(
        'conversations/$conversationId/archive',
        body: {'archived': archived},
        bearerToken: _token,
      ),
    );
  }

  @override
  Future<void> setMuted(String conversationId, {required bool muted}) async {
    await _authorized(
      () => _client.patchJson(
        'conversations/$conversationId/mute',
        body: {'muted': muted},
        bearerToken: _token,
      ),
    );
  }

  // ── Private helpers ────────────────────────────────────────────────────────

  String get _token {
    final token = authSessionStore.accessToken;
    if (token == null || token.isEmpty) {
      throw const ApiException('Please sign in to access messages.');
    }
    return token;
  }

  /// Handles common exceptions uniformly.
  Future<T> _authorized<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on ApiException {
      rethrow;
    } on FormatException {
      throw const ApiException('The server returned an unreadable response.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection.',
      );
    }
  }

  /// Unwraps the `data` key from a GlobalResponse envelope, or returns the
  /// response map itself if there is no envelope (direct serialization).
  Object? _unwrapData(Object? response) {
    if (response is Map<String, dynamic> && response.containsKey('data')) {
      return response['data'];
    }
    return response;
  }
}
