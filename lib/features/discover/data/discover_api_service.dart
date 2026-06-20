import 'dart:async';
import 'dart:io';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/data/authenticated_api_client.dart';
import '../../auth/data/auth_session_store.dart';
import 'discover_models.dart';

abstract class DiscoverFeedRepository {
  Future<DiscoverFeedPage> fetchFeed({String? cursor, int limit = 20});
  Future<DiscoverPost> fetchPost(String postId);
  Future<DiscoverPost> createPost(DiscoverCreatePostDraft draft);
  Future<DiscoverFollowState> followUser(String targetUserId);
  Future<DiscoverFollowState> unfollowUser(String targetUserId);
  Future<DiscoverToggleEngagementState> togglePostLike(String postId);
  Future<DiscoverPost> repostPost(String postId);
  Future<DiscoverShareState> sharePost(String postId);
  Future<void> deletePost(String postId);
  Future<DiscoverCommentsPage> fetchComments({
    required String postId,
    String? cursor,
    int limit = 20,
    DiscoverCommentSort sort = DiscoverCommentSort.top,
    int replyPreview = 2,
  });
  Future<DiscoverCommentRepliesPage> fetchCommentReplies({
    required String parentId,
    String? cursor,
    int limit = 10,
  });
  Future<DiscoverComment> createComment({
    required String postId,
    required String body,
    String? parentId,
  });
  Future<DiscoverCommentLikeState> toggleCommentLike(String commentId);
  void close();
}

class DiscoverApiService implements DiscoverFeedRepository {
  DiscoverApiService({ApiClient? client})
    : _client = client ?? authenticatedApiClient();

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

  @override
  Future<DiscoverPost> fetchPost(String postId) async {
    final accessToken = authSessionStore.accessToken;
    final path = accessToken == null || accessToken.isEmpty
        ? 'discovery/public/posts/${Uri.encodeComponent(postId)}'
        : 'discovery/posts/${Uri.encodeComponent(postId)}';

    try {
      final response = await _client.getJson(path, bearerToken: accessToken);
      final payload = response['data'] is Map<String, dynamic>
          ? response['data'] as Map<String, dynamic>
          : response;
      final post = DiscoverPost.fromJson(payload, 0);
      if (post == null) {
        throw const ApiException(
          'The Discover post response could not be read.',
        );
      }
      return post;
    } on ApiException {
      rethrow;
    } on FormatException {
      throw const ApiException('The Discover post response could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }

  @override
  Future<DiscoverPost> createPost(DiscoverCreatePostDraft draft) async {
    String? mediaKey;
    final attachment = draft.attachment;

    if (attachment != null) {
      final presigned = await _createPresignedUpload(draft, attachment);
      await _uploadAttachment(presigned, attachment);
      mediaKey = presigned.key;
    }

    final response = await _postAuthedJson(
      'discovery/posts',
      draft.toJson(mediaKey: mediaKey),
      errorMessage: 'Please sign in to create posts.',
      responseMessage: 'The created post response could not be read.',
    );
    final payload = response['data'] is Map<String, dynamic>
        ? response['data'] as Map<String, dynamic>
        : response;
    final post = DiscoverPost.fromJson(payload, 0);
    if (post == null) {
      throw const ApiException('The created post response could not be read.');
    }
    return post;
  }

  @override
  Future<DiscoverFollowState> followUser(String targetUserId) async {
    final response = await _mutateFollow(targetUserId, shouldFollow: true);
    return DiscoverFollowState.fromJson(response);
  }

  @override
  Future<DiscoverFollowState> unfollowUser(String targetUserId) async {
    final response = await _mutateFollow(targetUserId, shouldFollow: false);
    return DiscoverFollowState.fromJson(response);
  }

  @override
  Future<DiscoverToggleEngagementState> togglePostLike(String postId) async {
    final response = await _postAuthedJson(
      'discovery/posts/${Uri.encodeComponent(postId)}/like',
      const {},
      errorMessage: 'Please sign in to like posts.',
    );
    return DiscoverToggleEngagementState.fromJson(response);
  }

  @override
  Future<DiscoverPost> repostPost(String postId) async {
    final response = await _postAuthedJson(
      'discovery/posts/${Uri.encodeComponent(postId)}/repost',
      const {'kind': 'SIMPLE'},
      errorMessage: 'Please sign in to repost.',
    );
    final payload = response['data'] is Map<String, dynamic>
        ? response['data'] as Map<String, dynamic>
        : response;
    final post = DiscoverPost.fromJson(payload, 0);
    if (post == null) {
      throw const ApiException('The repost response could not be read.');
    }
    return post;
  }

  @override
  Future<DiscoverShareState> sharePost(String postId) async {
    final response = await _postAuthedJson(
      'discovery/posts/${Uri.encodeComponent(postId)}/share',
      const {},
      errorMessage: 'Please sign in to record shares.',
    );
    return DiscoverShareState.fromJson(response);
  }

  @override
  Future<void> deletePost(String postId) async {
    final accessToken = _requireAccessToken('Please sign in to delete posts.');

    try {
      await _client.deleteJson(
        'discovery/posts/${Uri.encodeComponent(postId)}',
        bearerToken: accessToken,
      );
    } on ApiException {
      rethrow;
    } on FormatException {
      throw const ApiException('The delete response could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }

  @override
  Future<DiscoverCommentsPage> fetchComments({
    required String postId,
    String? cursor,
    int limit = 20,
    DiscoverCommentSort sort = DiscoverCommentSort.top,
    int replyPreview = 2,
  }) async {
    final accessToken = _requireAccessToken('Please sign in to load comments.');

    try {
      final response = await _client.getJson(
        'discovery/posts/${Uri.encodeComponent(postId)}/comments',
        queryParameters: {
          'sort': sort.apiValue,
          'limit': '$limit',
          'replyPreview': '$replyPreview',
          if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
        },
        bearerToken: accessToken,
      );
      return DiscoverCommentsPage.fromJson(response);
    } on ApiException {
      rethrow;
    } on FormatException {
      throw const ApiException('The comments response could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }

  @override
  Future<DiscoverCommentRepliesPage> fetchCommentReplies({
    required String parentId,
    String? cursor,
    int limit = 10,
  }) async {
    final accessToken = _requireAccessToken('Please sign in to load replies.');

    try {
      final response = await _client.getJson(
        'discovery/comments/${Uri.encodeComponent(parentId)}/replies',
        queryParameters: {
          'limit': '$limit',
          if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
        },
        bearerToken: accessToken,
      );
      return DiscoverCommentRepliesPage.fromJson(response);
    } on ApiException {
      rethrow;
    } on FormatException {
      throw const ApiException('The replies response could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }

  @override
  Future<DiscoverComment> createComment({
    required String postId,
    required String body,
    String? parentId,
  }) async {
    final payload = await _postAuthedJson(
      'discovery/posts/${Uri.encodeComponent(postId)}/comments',
      {
        'body': body,
        if (parentId != null && parentId.isNotEmpty) 'parentId': parentId,
      },
      errorMessage: 'Please sign in to comment.',
      responseMessage: 'The comment response could not be read.',
    );
    final comment = DiscoverComment.fromJson(
      payload['data'] is Map<String, dynamic> ? payload['data'] : payload,
    );
    if (comment == null) {
      throw const ApiException('The comment response could not be read.');
    }
    return comment;
  }

  @override
  Future<DiscoverCommentLikeState> toggleCommentLike(String commentId) async {
    final response = await _postAuthedJson(
      'discovery/comments/${Uri.encodeComponent(commentId)}/like',
      const {},
      errorMessage: 'Please sign in to like comments.',
      responseMessage: 'The comment like response could not be read.',
    );
    return DiscoverCommentLikeState.fromJson(response);
  }

  Future<Map<String, dynamic>> _mutateFollow(
    String targetUserId, {
    required bool shouldFollow,
  }) async {
    final accessToken = authSessionStore.accessToken;
    if (accessToken == null || accessToken.isEmpty) {
      throw const ApiException('Please sign in to update follows.');
    }

    final path = 'users/${Uri.encodeComponent(targetUserId)}/follow';

    try {
      return shouldFollow
          ? await _client.postJson(
              path,
              body: const {},
              bearerToken: accessToken,
            )
          : await _client.deleteJson(path, bearerToken: accessToken);
    } on ApiException {
      rethrow;
    } on FormatException {
      throw const ApiException('The follow response could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }

  Future<DiscoverPresignedUpload> _createPresignedUpload(
    DiscoverCreatePostDraft draft,
    DiscoverPostAttachment attachment,
  ) async {
    final response = await _postAuthedJson(
      'discovery/uploads/presign',
      {
        'fileName': attachment.fileName,
        'contentType': attachment.contentType,
        'contentLength': attachment.contentLength,
        'mediaKind': draft.mediaKind,
      },
      errorMessage: 'Please sign in to upload media.',
      responseMessage: 'The upload response could not be read.',
    );
    try {
      return DiscoverPresignedUpload.fromJson(response);
    } on FormatException {
      throw const ApiException('The upload response could not be read.');
    }
  }

  Future<void> _uploadAttachment(
    DiscoverPresignedUpload presigned,
    DiscoverPostAttachment attachment,
  ) async {
    try {
      final uploadStream = attachment.readStream ?? _fileStream(attachment);
      await _client.uploadStream(
        presigned.uploadUrl,
        method: presigned.method,
        stream: uploadStream,
        contentLength: attachment.contentLength,
        headers: presigned.headers,
        contentType: attachment.contentType,
      );
    } on ApiException {
      rethrow;
    } on FileSystemException {
      throw const ApiException('The selected file could not be read.');
    } on TimeoutException {
      throw const ApiException('The upload took too long.');
    } on SocketException {
      throw const ApiException(
        'Could not upload media. Check your connection and try again.',
      );
    }
  }

  Stream<List<int>> _fileStream(DiscoverPostAttachment attachment) {
    final path = attachment.path;
    if (path == null || path.isEmpty) {
      throw const FileSystemException('Missing selected file path.');
    }
    return File(path).openRead();
  }

  Future<Map<String, dynamic>> _postAuthedJson(
    String path,
    Map<String, dynamic> body, {
    required String errorMessage,
    String responseMessage = 'The engagement response could not be read.',
  }) async {
    final accessToken = _requireAccessToken(errorMessage);

    try {
      return await _client.postJson(path, body: body, bearerToken: accessToken);
    } on ApiException {
      rethrow;
    } on FormatException {
      throw ApiException(responseMessage);
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }

  String _requireAccessToken(String message) {
    final accessToken = authSessionStore.accessToken;
    if (accessToken == null || accessToken.isEmpty) {
      throw ApiException(message);
    }
    return accessToken;
  }
}
