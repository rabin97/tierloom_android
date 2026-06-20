import 'dart:async';

import 'package:socket_io_client/socket_io_client.dart' as io;

import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/data/authenticated_api_client.dart';
import '../../auth/data/auth_session_store.dart';
import 'messaging_models.dart';

class MessagingSocketNewMessage {
  const MessagingSocketNewMessage({
    required this.conversationId,
    required this.message,
  });

  final String conversationId;
  final ChatMessage message;
}

class MessagingSocketMessageDelivered {
  const MessagingSocketMessageDelivered({
    required this.conversationId,
    required this.messageId,
    required this.deliveredAt,
    this.deliveredTo,
  });

  final String conversationId;
  final String messageId;
  final DateTime deliveredAt;
  final String? deliveredTo;
}

class MessagingSocketMessagesRead {
  const MessagingSocketMessagesRead({
    required this.conversationId,
    required this.readBy,
    required this.readAt,
  });

  final String conversationId;
  final String readBy;
  final DateTime readAt;
}

class MessagingSocketTyping {
  const MessagingSocketTyping({
    required this.conversationId,
    required this.userId,
    required this.isTyping,
  });

  final String conversationId;
  final String userId;
  final bool isTyping;
}

class MessagingSocketService {
  MessagingSocketService({ApiClient? client})
    : _client = client ?? authenticatedApiClient();

  final ApiClient _client;
  io.Socket? _socket;
  String? _joinedConversationId;
  bool _isDisposed = false;

  final _connectedController = StreamController<void>.broadcast();
  final _newMessageController =
      StreamController<MessagingSocketNewMessage>.broadcast();
  final _messageDeliveredController =
      StreamController<MessagingSocketMessageDelivered>.broadcast();
  final _messagesReadController =
      StreamController<MessagingSocketMessagesRead>.broadcast();
  final _typingController = StreamController<MessagingSocketTyping>.broadcast();

  Stream<void> get connected => _connectedController.stream;
  Stream<MessagingSocketNewMessage> get newMessages =>
      _newMessageController.stream;
  Stream<MessagingSocketMessageDelivered> get messageDelivered =>
      _messageDeliveredController.stream;
  Stream<MessagingSocketMessagesRead> get messagesRead =>
      _messagesReadController.stream;
  Stream<MessagingSocketTyping> get typing => _typingController.stream;

  bool get isConnected => _socket?.connected == true;

  void connect() {
    if (_isDisposed) return;
    final socket = _socket ??= _createSocket();
    if (!socket.connected) socket.connect();
  }

  void joinConversation(String conversationId) {
    _joinedConversationId = conversationId;
    connect();
    _emit('join_conversation', {'conversationId': conversationId});
  }

  void leaveConversation(String conversationId) {
    if (_joinedConversationId == conversationId) _joinedConversationId = null;
    _emit('leave_conversation', {'conversationId': conversationId});
  }

  Future<ChatMessage> sendMessage(
    String conversationId,
    String content, {
    List<String> mediaUrls = const [],
  }) async {
    connect();
    final response = await _emitWithAck('send_message', {
      'conversationId': conversationId,
      'content': content,
      if (mediaUrls.isNotEmpty) 'mediaUrls': mediaUrls,
    });

    if (response['error'] is String) {
      throw ApiException(response['error'] as String);
    }

    final rawMessage = response['message'];
    if (rawMessage is Map) {
      return ChatMessage.fromJson(Map<String, dynamic>.from(rawMessage));
    }

    throw const ApiException('Failed to send message.');
  }

  Future<void> markRead(String conversationId) async {
    connect();
    final response = await _emitWithAck('mark_read', {
      'conversationId': conversationId,
    });
    if (response['error'] is String) {
      throw ApiException(response['error'] as String);
    }
  }

  void startTyping(String conversationId) {
    _emit('typing_start', {'conversationId': conversationId});
  }

  void stopTyping(String conversationId) {
    _emit('typing_stop', {'conversationId': conversationId});
  }

  void dispose() {
    _isDisposed = true;
    _socket?.dispose();
    _socket = null;
    _client.close();
    _connectedController.close();
    _newMessageController.close();
    _messageDeliveredController.close();
    _messagesReadController.close();
    _typingController.close();
  }

  io.Socket _createSocket() {
    final socket = io.io(
      '${ApiConfig.socketBaseUri}/messaging',
      io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(double.infinity)
          .setReconnectionDelay(500)
          .setReconnectionDelayMax(5000)
          .setTimeout(10000)
          .enableForceNew()
          .setAuthFn((callback) {
            _issueSocketTicket()
                .then((ticket) => callback({'ticket': ticket}))
                .catchError((_) => callback(<String, dynamic>{}));
          })
          .build(),
    );

    socket.onConnect((_) {
      if (_isDisposed) return;
      final joined = _joinedConversationId;
      if (joined != null) {
        _emit('join_conversation', {'conversationId': joined});
      }
      _connectedController.add(null);
    });

    socket.on('new_message', _handleNewMessage);
    socket.on('message_delivered', _handleMessageDelivered);
    socket.on('messages_read', _handleMessagesRead);
    socket.on('typing', _handleTyping);

    return socket;
  }

  Future<String> _issueSocketTicket() async {
    final token = authSessionStore.accessToken;
    if (token == null || token.isEmpty) {
      throw const ApiException('Please sign in to connect messages.');
    }

    final response = await _client.postJson(
      'auth/socket-ticket',
      body: const {},
      queryParameters: const {'scope': 'messaging'},
      bearerToken: token,
    );

    final payload = response.containsKey('data') ? response['data'] : response;
    if (payload is Map<String, dynamic>) {
      final ticket = payload['ticket'];
      if (ticket is String && ticket.isNotEmpty) return ticket;
    }
    throw const ApiException('Could not connect messages.');
  }

  Future<Map<String, dynamic>> _emitWithAck(
    String event,
    Map<String, dynamic> payload,
  ) async {
    final socket = _socket;
    if (socket == null) {
      throw const ApiException('Messages are not connected yet.');
    }

    final completer = Completer<Map<String, dynamic>>();
    final timer = Timer(const Duration(seconds: 8), () {
      if (!completer.isCompleted) {
        completer.completeError(
          const ApiException('Messages connection timed out.'),
        );
      }
    });

    try {
      socket.emitWithAck(
        event,
        payload,
        ack: (dynamic response, [dynamic second]) {
          if (completer.isCompleted) return;
          final normalized = _ackMap(response, second);
          completer.complete(normalized ?? const {});
        },
      );
    } catch (_) {
      timer.cancel();
      throw const ApiException('Messages are not connected yet.');
    }

    try {
      return await completer.future;
    } finally {
      timer.cancel();
    }
  }

  void _emit(String event, Map<String, dynamic> payload) {
    final socket = _socket;
    if (socket == null) return;
    socket.emit(event, payload);
  }

  void _handleNewMessage(dynamic data) {
    final payload = _map(data);
    if (payload == null) return;
    final messageJson = payload['message'];
    if (messageJson is! Map) return;

    final conversationId = _str(payload['conversationId']);
    final message = ChatMessage.fromJson(
      Map<String, dynamic>.from(messageJson),
    );
    if (conversationId == null || message.id.isEmpty) return;

    _newMessageController.add(
      MessagingSocketNewMessage(
        conversationId: conversationId,
        message: message,
      ),
    );
  }

  void _handleMessageDelivered(dynamic data) {
    final payload = _map(data);
    if (payload == null) return;

    final conversationId = _str(payload['conversationId']);
    final messageId = _str(payload['messageId']);
    final deliveredAt = _date(payload['deliveredAt']);
    if (conversationId == null || messageId == null || deliveredAt == null) {
      return;
    }

    _messageDeliveredController.add(
      MessagingSocketMessageDelivered(
        conversationId: conversationId,
        messageId: messageId,
        deliveredAt: deliveredAt,
        deliveredTo: _str(payload['deliveredTo']),
      ),
    );
  }

  void _handleMessagesRead(dynamic data) {
    final payload = _map(data);
    if (payload == null) return;

    final conversationId = _str(payload['conversationId']);
    final readBy = _str(payload['readBy']);
    final readAt = _date(payload['readAt']);
    if (conversationId == null || readBy == null || readAt == null) return;

    _messagesReadController.add(
      MessagingSocketMessagesRead(
        conversationId: conversationId,
        readBy: readBy,
        readAt: readAt,
      ),
    );
  }

  void _handleTyping(dynamic data) {
    final payload = _map(data);
    if (payload == null) return;

    final conversationId = _str(payload['conversationId']);
    final userId = _str(payload['userId']);
    final isTyping = payload['isTyping'];
    if (conversationId == null || userId == null || isTyping is! bool) return;

    _typingController.add(
      MessagingSocketTyping(
        conversationId: conversationId,
        userId: userId,
        isTyping: isTyping,
      ),
    );
  }
}

Map<String, dynamic>? _map(Object? value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  return null;
}

String? _str(Object? value) {
  if (value is String && value.isNotEmpty) return value;
  if (value is num && value.isFinite) return value.toString();
  return null;
}

DateTime? _date(Object? value) {
  if (value is DateTime) return value;
  if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
  return null;
}

Map<String, dynamic>? _ackMap(Object? response, [Object? second]) {
  if (response is Map) return Map<String, dynamic>.from(response);
  if (second is Map) return Map<String, dynamic>.from(second);

  if (response is List && response.isNotEmpty) {
    final first = response.first;
    if (first is Map) return Map<String, dynamic>.from(first);
  }
  if (second is List && second.isNotEmpty) {
    final first = second.first;
    if (first is Map) return Map<String, dynamic>.from(first);
  }

  return null;
}
