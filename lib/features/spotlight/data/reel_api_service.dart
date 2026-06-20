import 'dart:async';
import 'dart:io';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/data/authenticated_api_client.dart';
import '../../auth/data/auth_session_store.dart';
import 'reel_models.dart';

enum ReelFeedScope {
  all('ALL'),
  saved('SAVED'),
  creator('CREATOR');

  const ReelFeedScope(this.apiValue);

  final String apiValue;
}

abstract class ReelFeedRepository {
  Future<ReelFeedPage> fetchFeed({
    String? cursor,
    int limit = 12,
    ReelFeedScope scope = ReelFeedScope.all,
    String? creator,
    String? tag,
  });
  Future<SpotlightReel> fetchReel(String reelId);
  Future<SpotlightReel> createReel(
    ReelCreateDraft draft, {
    ReelPublishProgress? onProgress,
  });
  Future<ReelToggleState> toggleLike(String reelId);
  Future<ReelToggleState> toggleSave(String reelId);
  Future<ReelShareState> shareReel(String reelId, {String? target});
  Future<ReelFollowState> followCreator(String reelId);
  Future<void> trackView({
    required String reelId,
    required String eventId,
    String event = 'VIEWED',
    int watchDurationMs = 0,
    int completionPercentage = 0,
    String source = 'spotlight',
  });
  Future<ReelCommentsPage> fetchComments({
    required String reelId,
    String? cursor,
    int limit = 20,
    String sort = 'new',
    int replyPreview = 2,
  });
  Future<ReelCommentsPage> fetchReplies({
    required String parentId,
    String? cursor,
    int limit = 10,
  });
  Future<ReelComment> createComment({
    required String reelId,
    required String body,
    String? parentId,
  });
  Future<ReelCommentLikeState> toggleCommentLike(String commentId);
  Future<void> deleteComment(String commentId);
  void close();
}

class ReelApiService implements ReelFeedRepository {
  ReelApiService({ApiClient? client})
    : _client = client ?? authenticatedApiClient();

  final ApiClient _client;

  @override
  void close() => _client.close();

  @override
  Future<ReelFeedPage> fetchFeed({
    String? cursor,
    int limit = 12,
    ReelFeedScope scope = ReelFeedScope.all,
    String? creator,
    String? tag,
  }) async {
    final accessToken = _requireAccessToken('Please sign in to load reels.');

    try {
      final response = await _client.getJson(
        'reels/feed',
        queryParameters: {
          'scope': scope.apiValue,
          'limit': '$limit',
          if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
          if (creator != null && creator.isNotEmpty) 'creator': creator,
          if (tag != null && tag.isNotEmpty) 'tag': tag,
        },
        bearerToken: accessToken,
      );
      return ReelFeedPage.fromJson(response);
    } on ApiException {
      rethrow;
    } on FormatException {
      throw const ApiException('The reels feed response could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }

  @override
  Future<SpotlightReel> fetchReel(String reelId) async {
    final accessToken = authSessionStore.accessToken;
    final path = accessToken == null || accessToken.isEmpty
        ? 'reels/public/${Uri.encodeComponent(reelId)}'
        : 'reels/${Uri.encodeComponent(reelId)}';

    try {
      final response = await _client.getJson(path, bearerToken: accessToken);
      final payload = response['data'] is Map<String, dynamic>
          ? response['data'] as Map<String, dynamic>
          : response;
      final reel = SpotlightReel.fromJson(payload, 0);
      if (reel == null) {
        throw const ApiException('The reel response could not be read.');
      }
      return reel;
    } on ApiException {
      rethrow;
    } on FormatException {
      throw const ApiException('The reel response could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }

  @override
  Future<SpotlightReel> createReel(
    ReelCreateDraft draft, {
    ReelPublishProgress? onProgress,
  }) async {
    onProgress?.call(ReelPublishStage.preparing, null);
    final isImageAttachment = draft.attachment.contentType
        .toLowerCase()
        .startsWith('image/');
    final presigned = await _createPresignedUpload(
      draft.attachment,
      uploadType: isImageAttachment ? 'COVER_IMAGE' : 'VIDEO',
    );
    await _uploadAttachment(
      presigned,
      draft.attachment,
      onProgress: (progress) {
        onProgress?.call(ReelPublishStage.uploadingVideo, progress);
      },
    );

    ReelPresignedUpload? coverUpload;
    final coverAttachment = draft.coverAttachment;
    if (coverAttachment != null) {
      coverUpload = await _createPresignedUpload(
        coverAttachment,
        uploadType: 'COVER_IMAGE',
      );
      await _uploadAttachment(
        coverUpload,
        coverAttachment,
        onProgress: (progress) {
          onProgress?.call(ReelPublishStage.uploadingCover, progress);
        },
      );
    }

    onProgress?.call(ReelPublishStage.publishing, null);

    final response = await _postAuthedJson(
      'reels',
      {
        'caption': draft.caption,
        'reelType': draft.reelType,
        'videoUrl': presigned.publicUrl,
        'videoKey': presigned.key,
        if (!isImageAttachment) 'playbackUrl': presigned.publicUrl,
        if (isImageAttachment) ...{
          'coverImageUrl': presigned.publicUrl,
          'coverImageKey': presigned.key,
          'thumbnailUrl': presigned.publicUrl,
          'thumbnailKey': presigned.key,
        },
        if (coverUpload != null) ...{
          'coverImageUrl': coverUpload.publicUrl,
          'coverImageKey': coverUpload.key,
          'thumbnailUrl': coverUpload.publicUrl,
          'thumbnailKey': coverUpload.key,
        },
        'durationMs': draft.durationMs.clamp(1, 90000),
        'status': 'PUBLISHED',
        'visibility': draft.visibility,
        if (draft.width != null) 'width': draft.width,
        if (draft.height != null) 'height': draft.height,
        if (draft.hashtags.isNotEmpty) 'hashtags': draft.hashtags,
        if (draft.brandMentions.isNotEmpty)
          'brandMentions': draft.brandMentions,
        if (draft.campaignTags.isNotEmpty) 'campaignTags': draft.campaignTags,
        if (draft.taggedUsers.isNotEmpty) 'taggedUsers': draft.taggedUsers,
        if (draft.mentionedUsers.isNotEmpty)
          'mentionedUsers': draft.mentionedUsers,
        if (draft.location != null && draft.location!.isNotEmpty)
          'location': draft.location,
        if (draft.musicName != null && draft.musicName!.isNotEmpty)
          'musicName': draft.musicName,
        if (draft.musicArtist != null && draft.musicArtist!.isNotEmpty)
          'musicArtist': draft.musicArtist,
        if (draft.musicDurationMs != null)
          'musicDurationMs': draft.musicDurationMs,
        'allowComments': draft.allowComments,
        'allowLikes': draft.allowLikes,
        'allowShares': draft.allowShares,
      },
      errorMessage: 'Please sign in to create reels.',
      responseMessage: 'The created reel response could not be read.',
    );
    final payload = response['data'] is Map<String, dynamic>
        ? response['data'] as Map<String, dynamic>
        : response;
    final reel = SpotlightReel.fromJson(payload, 0);
    if (reel == null) {
      throw const ApiException('The created reel response could not be read.');
    }
    onProgress?.call(ReelPublishStage.success, 1);
    return reel;
  }

  @override
  Future<ReelToggleState> toggleLike(String reelId) async {
    final response = await _postAuthedJson(
      'reels/${Uri.encodeComponent(reelId)}/like',
      const {},
      errorMessage: 'Please sign in to like reels.',
    );
    return ReelToggleState.likeFromJson(response);
  }

  @override
  Future<ReelToggleState> toggleSave(String reelId) async {
    final response = await _postAuthedJson(
      'reels/${Uri.encodeComponent(reelId)}/save',
      const {},
      errorMessage: 'Please sign in to save reels.',
    );
    return ReelToggleState.saveFromJson(response);
  }

  @override
  Future<ReelShareState> shareReel(String reelId, {String? target}) async {
    final response = await _postAuthedJson(
      'reels/${Uri.encodeComponent(reelId)}/share',
      {if (target != null && target.isNotEmpty) 'target': target},
      errorMessage: 'Please sign in to share reels.',
    );
    return ReelShareState.fromJson(response);
  }

  @override
  Future<ReelFollowState> followCreator(String reelId) async {
    final response = await _postAuthedJson(
      'reels/${Uri.encodeComponent(reelId)}/follow-creator',
      const {},
      errorMessage: 'Please sign in to follow creators.',
    );
    return ReelFollowState.fromJson(response);
  }

  @override
  Future<void> trackView({
    required String reelId,
    required String eventId,
    String event = 'VIEWED',
    int watchDurationMs = 0,
    int completionPercentage = 0,
    String source = 'spotlight',
  }) async {
    await _postAuthedJson(
      'reels/views/batch',
      {
        'events': [
          {
            'eventId': eventId,
            'reelId': reelId,
            'event': event,
            'watchDurationMs': watchDurationMs,
            'completionPercentage': completionPercentage,
            'source': source,
          },
        ],
      },
      errorMessage: 'Please sign in to record reel views.',
      responseMessage: 'The reel view response could not be read.',
    );
  }

  @override
  Future<ReelCommentsPage> fetchComments({
    required String reelId,
    String? cursor,
    int limit = 20,
    String sort = 'new',
    int replyPreview = 2,
  }) async {
    final accessToken = _requireAccessToken('Please sign in to load comments.');

    try {
      final response = await _client.getJson(
        'reels/${Uri.encodeComponent(reelId)}/comments',
        queryParameters: {
          'sort': sort,
          'limit': '$limit',
          'replyPreview': '$replyPreview',
          if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
        },
        bearerToken: accessToken,
      );
      return ReelCommentsPage.fromJson(response);
    } on ApiException {
      rethrow;
    } on FormatException {
      throw const ApiException('The reel comments response could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }

  @override
  Future<ReelCommentsPage> fetchReplies({
    required String parentId,
    String? cursor,
    int limit = 10,
  }) async {
    final accessToken = _requireAccessToken('Please sign in to load replies.');

    try {
      final response = await _client.getJson(
        'reels/comments/${Uri.encodeComponent(parentId)}/replies',
        queryParameters: {
          'limit': '$limit',
          if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
        },
        bearerToken: accessToken,
      );
      return ReelCommentsPage.fromJson(response);
    } on ApiException {
      rethrow;
    } on FormatException {
      throw const ApiException('The reel replies response could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }

  @override
  Future<ReelComment> createComment({
    required String reelId,
    required String body,
    String? parentId,
  }) async {
    final response = await _postAuthedJson(
      'reels/${Uri.encodeComponent(reelId)}/comments',
      {
        'body': body,
        if (parentId != null && parentId.isNotEmpty) 'parentId': parentId,
      },
      errorMessage: 'Please sign in to comment.',
      responseMessage: 'The reel comment response could not be read.',
    );
    final payload = response['data'] is Map<String, dynamic>
        ? response['data'] as Map<String, dynamic>
        : response;
    final comment = ReelComment.fromJson(payload);
    if (comment == null) {
      throw const ApiException('The reel comment response could not be read.');
    }
    return comment;
  }

  @override
  Future<ReelCommentLikeState> toggleCommentLike(String commentId) async {
    final response = await _postAuthedJson(
      'reels/comments/${Uri.encodeComponent(commentId)}/like',
      const {},
      errorMessage: 'Please sign in to like comments.',
      responseMessage: 'The reel comment like response could not be read.',
    );
    return ReelCommentLikeState.fromJson(response);
  }

  @override
  Future<void> deleteComment(String commentId) async {
    final accessToken = _requireAccessToken(
      'Please sign in to delete comments.',
    );

    try {
      await _client.deleteJson(
        'reels/comments/${Uri.encodeComponent(commentId)}',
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

  Future<Map<String, dynamic>> _postAuthedJson(
    String path,
    Map<String, dynamic> body, {
    required String errorMessage,
    String responseMessage = 'The reel response could not be read.',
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

  Future<ReelPresignedUpload> _createPresignedUpload(
    ReelAttachment attachment, {
    required String uploadType,
  }) async {
    final response = await _postAuthedJson(
      'reels/uploads/presign',
      {
        'uploadType': uploadType,
        'fileName': attachment.fileName,
        'contentType': attachment.contentType,
        'contentLength': attachment.contentLength,
      },
      errorMessage: 'Please sign in to upload reels.',
      responseMessage: 'The upload response could not be read.',
    );
    try {
      return ReelPresignedUpload.fromJson(response);
    } on FormatException {
      throw const ApiException('The upload response could not be read.');
    }
  }

  Future<void> _uploadAttachment(
    ReelPresignedUpload presigned,
    ReelAttachment attachment, {
    void Function(double progress)? onProgress,
  }) async {
    try {
      final uploadStream = attachment.readStream ?? _fileStream(attachment);
      await _client.uploadStream(
        presigned.uploadUrl,
        method: presigned.method,
        stream: uploadStream,
        contentLength: attachment.contentLength,
        headers: presigned.headers,
        contentType: attachment.contentType,
        onProgress: (sentBytes, totalBytes) {
          if (totalBytes <= 0) return;
          onProgress?.call((sentBytes / totalBytes).clamp(0, 1).toDouble());
        },
      );
    } on ApiException {
      rethrow;
    } on FileSystemException {
      throw const ApiException('The selected video could not be read.');
    } on TimeoutException {
      throw const ApiException('The upload took too long.');
    } on SocketException {
      throw const ApiException(
        'Could not upload video. Check your connection and try again.',
      );
    }
  }

  Stream<List<int>> _fileStream(ReelAttachment attachment) {
    final path = attachment.path;
    if (path == null || path.isEmpty) {
      throw const FileSystemException('Missing selected file path.');
    }
    return File(path).openRead();
  }

  String _requireAccessToken(String message) {
    final accessToken = authSessionStore.accessToken;
    if (accessToken == null || accessToken.isEmpty) {
      throw ApiException(message);
    }
    return accessToken;
  }
}
