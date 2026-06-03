import 'dart:async';
import 'dart:convert';

class DiscoverFeedPage {
  const DiscoverFeedPage({
    required this.posts,
    required this.nextCursor,
    required this.hasMore,
  });

  final List<DiscoverPost> posts;
  final String? nextCursor;
  final bool hasMore;

  factory DiscoverFeedPage.fromJson(Map<String, dynamic> json) {
    final payload = _record(json['data']) ?? json;
    final rawItems =
        _list(payload['items']) ?? _list(payload['posts']) ?? const [];

    return DiscoverFeedPage(
      posts: rawItems.indexed
          .map((entry) => DiscoverPost.fromJson(entry.$2, entry.$1))
          .whereType<DiscoverPost>()
          .toList(),
      nextCursor:
          _string(payload['nextCursor']) ??
          _string(payload['nextToken']) ??
          _string(_record(payload['pageInfo'])?['nextCursor']),
      hasMore:
          _bool(payload['hasMore']) ??
          _bool(_record(payload['pageInfo'])?['hasMore']) ??
          (_string(payload['nextCursor']) != null),
    );
  }
}

class DiscoverPost {
  const DiscoverPost({
    required this.id,
    this.actorId,
    this.originalPostId,
    required this.role,
    required this.actorName,
    required this.actorHandle,
    required this.actorRoleLabel,
    required this.timestampLabel,
    required this.tone,
    required this.formatLabel,
    required this.title,
    required this.body,
    required this.bodyJson,
    required this.mediaKind,
    required this.mediaTitle,
    required this.mediaMeta,
    required this.mediaAspectRatio,
    required this.engagement,
    required this.viewerLiked,
    required this.viewerFollowing,
    required this.viewerReposted,
    this.actorAvatarUrl,
    this.mediaUrl,
    this.previewImageUrl,
  });

  final String id;
  final String? actorId;
  final String? originalPostId;
  final String role;
  final String actorName;
  final String actorHandle;
  final String? actorAvatarUrl;
  final String actorRoleLabel;
  final String timestampLabel;
  final DiscoverTone tone;
  final String formatLabel;
  final String title;
  final String body;
  final Map<String, Object?>? bodyJson;
  final DiscoverMediaKind mediaKind;
  final String mediaTitle;
  final String mediaMeta;
  final String? mediaUrl;
  final String? previewImageUrl;
  final String mediaAspectRatio;
  final DiscoverEngagement engagement;
  final bool viewerLiked;
  final bool viewerFollowing;
  final bool viewerReposted;

  bool get shouldClampBody => _plainTextFromTiptap(bodyJson, body).length > 90;
  String get repostTargetId => originalPostId ?? id;

  static DiscoverPost? fromJson(Object? input, int index) {
    final json = _record(input);
    if (json == null) return null;

    final author = _record(json['author']);
    final media = _record(json['media']);
    final repost = _record(json['repost']);
    final repostOriginal = _record(repost?['original']);
    final role = _role(
      json['role'] ?? json['authorRole'] ?? json['systemRole'],
    );
    final mediaKind = _mediaKind(json, media);
    final bodyJson = _richTextJson(
      json['bodyJson'] ??
          json['contentJson'] ??
          json['jsonContent'] ??
          json['bodyContent'] ??
          json['content'],
    );
    final body =
        _string(json['body']) ??
        _string(json['content']) ??
        _string(json['caption']) ??
        _string(json['description']) ??
        _plainTextFromTiptap(bodyJson, '');
    final title =
        _string(json['title']) ??
        _string(json['headline']) ??
        (body.length > 96 ? '${body.substring(0, 96)}...' : body);

    return DiscoverPost(
      id: _string(json['id']) ?? 'server-post-${index + 1}',
      originalPostId:
          _string(json['originalPostId']) ??
          _string(json['sourcePostId']) ??
          _string(repostOriginal?['id']),
      actorId:
          _string(json['actorId']) ??
          _string(json['authorId']) ??
          _string(json['userId']) ??
          _string(author?['id']) ??
          _string(author?['userId']),
      role: role,
      actorName:
          _string(json['actorName']) ??
          _string(json['authorName']) ??
          _string(author?['name']) ??
          _string(author?['displayName']) ??
          'Tierloom member',
      actorHandle:
          _string(json['actorHandle']) ??
          _string(json['authorHandle']) ??
          _string(author?['handle']) ??
          '@${_string(json['username']) ?? _string(author?['username']) ?? 'tierloom'}',
      actorAvatarUrl: _displayUrl([
        json['actorAvatarUrl'],
        json['authorAvatarUrl'],
        json['avatarUrl'],
        json['logoUrl'],
        author?['avatarUrl'],
        author?['imageUrl'],
        author?['profileImageUrl'],
        author?['logoUrl'],
        _record(author?['creatorProfile'])?['avatarUrl'],
        _record(author?['brandProfile'])?['logoUrl'],
        _record(author?['agencyProfile'])?['logoUrl'],
      ]),
      actorRoleLabel:
          _string(json['actorRoleLabel']) ??
          _string(json['authorRoleLabel']) ??
          _roleLabel(role),
      timestampLabel:
          _string(json['timestampLabel']) ??
          _timestampLabel(
            _string(json['createdAt']) ?? _string(json['publishedAt']),
          ),
      tone: _tone(json['tone'], role),
      formatLabel:
          _string(json['formatLabel']) ??
          _string(json['postFormat']) ??
          _formatLabel(mediaKind),
      title: title.isEmpty ? 'Creator post' : title,
      body: body,
      bodyJson: bodyJson,
      mediaKind: mediaKind,
      mediaTitle:
          _string(json['mediaTitle']) ?? _string(media?['title']) ?? title,
      mediaMeta:
          _string(json['mediaMeta']) ??
          _string(media?['label']) ??
          _string(json['platform']) ??
          '',
      mediaUrl: _displayUrl([
        json['mediaUrl'],
        json['videoUrl'],
        json['imageUrl'],
        json['assetUrl'],
        json['url'],
        media?['url'],
        media?['src'],
      ]),
      previewImageUrl: _displayUrl([
        json['previewImageUrl'],
        json['posterUrl'],
        json['thumbnailUrl'],
        json['coverImageUrl'],
        media?['previewImageUrl'],
        media?['posterUrl'],
        media?['thumbnailUrl'],
      ]),
      mediaAspectRatio:
          _string(json['mediaAspectRatio']) ??
          _string(json['aspectRatio']) ??
          _string(media?['aspectRatio']) ??
          '',
      engagement: DiscoverEngagement.fromJson(json),
      viewerLiked: _viewerBool(json, 'liked', 'viewerHasLiked'),
      viewerFollowing: _viewerBool(json, 'following', 'viewerIsFollowing'),
      viewerReposted: _viewerBool(json, 'reposted', 'viewerHasReposted'),
    );
  }
}

class DiscoverToggleEngagementState {
  const DiscoverToggleEngagementState({
    required this.active,
    required this.count,
  });

  final bool active;
  final int count;

  factory DiscoverToggleEngagementState.fromJson(Map<String, dynamic> json) {
    final payload = _record(json['data']) ?? json;
    return DiscoverToggleEngagementState(
      active: _bool(payload['active']) ?? false,
      count: _count(payload['count'], null),
    );
  }
}

class DiscoverFollowState {
  const DiscoverFollowState({required this.isFollowing});

  final bool isFollowing;

  factory DiscoverFollowState.fromJson(Map<String, dynamic> json) {
    final payload = _record(json['data']) ?? json;
    return DiscoverFollowState(
      isFollowing:
          _bool(payload['isFollowing']) ?? _bool(payload['following']) ?? false,
    );
  }
}

class DiscoverShareState {
  const DiscoverShareState({
    required this.id,
    required this.shareCount,
    required this.alreadyShared,
  });

  final String id;
  final int shareCount;
  final bool alreadyShared;

  factory DiscoverShareState.fromJson(Map<String, dynamic> json) {
    final payload = _record(json['data']) ?? json;
    return DiscoverShareState(
      id: _string(payload['id']) ?? '',
      shareCount: _count(payload['shareCount'], payload['shares']),
      alreadyShared: _bool(payload['alreadyShared']) ?? false,
    );
  }
}

class DiscoverCreatePostDraft {
  const DiscoverCreatePostDraft({
    required this.title,
    required this.body,
    required this.bodyJson,
    required this.format,
    required this.formatLabel,
    required this.tone,
    required this.mediaKind,
    required this.mediaTitle,
    required this.mediaAspectRatio,
    required this.tags,
    required this.modes,
    this.mediaMeta,
    this.attachment,
  });

  final String title;
  final String body;
  final Map<String, Object?> bodyJson;
  final String format;
  final String formatLabel;
  final String tone;
  final String mediaKind;
  final String mediaTitle;
  final String? mediaMeta;
  final String? mediaAspectRatio;
  final List<String> tags;
  final List<String> modes;
  final DiscoverPostAttachment? attachment;

  Map<String, dynamic> toJson({String? mediaKey}) => {
    'title': title,
    'body': body,
    'bodyJson': bodyJson,
    'format': format,
    'formatLabel': formatLabel,
    'tone': tone,
    'mediaKind': mediaKind,
    'mediaTitle': mediaTitle,
    if (mediaMeta != null && mediaMeta!.isNotEmpty) 'mediaMeta': mediaMeta,
    if (mediaAspectRatio != null && mediaAspectRatio!.isNotEmpty)
      'mediaAspectRatio': mediaAspectRatio,
    if (mediaKey != null && mediaKey.isNotEmpty) 'mediaKey': mediaKey,
    if (tags.isNotEmpty) 'tags': tags,
    if (modes.isNotEmpty) 'modes': modes,
  };
}

class DiscoverPostAttachment {
  const DiscoverPostAttachment({
    this.path,
    this.readStream,
    required this.fileName,
    required this.contentType,
    required this.contentLength,
  });

  final String? path;
  final Stream<List<int>>? readStream;
  final String fileName;
  final String contentType;
  final int contentLength;
}

class DiscoverPresignedUpload {
  const DiscoverPresignedUpload({
    required this.uploadUrl,
    required this.publicUrl,
    required this.key,
    required this.method,
    required this.headers,
  });

  final Uri uploadUrl;
  final String publicUrl;
  final String key;
  final String method;
  final Map<String, String> headers;

  factory DiscoverPresignedUpload.fromJson(Map<String, dynamic> json) {
    final payload = _record(json['data']) ?? json;
    final uploadUrl = _string(payload['uploadUrl']);
    if (uploadUrl == null) {
      throw const FormatException('Missing upload URL.');
    }

    return DiscoverPresignedUpload(
      uploadUrl: Uri.parse(uploadUrl),
      publicUrl: _string(payload['publicUrl']) ?? '',
      key: _string(payload['key']) ?? '',
      method: _string(payload['method']) ?? 'PUT',
      headers: _headers(payload['headers']),
    );
  }
}

enum DiscoverCommentSort {
  top('top', 'Top'),
  newest('new', 'Newest'),
  oldest('old', 'Oldest');

  const DiscoverCommentSort(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

class DiscoverCommentsPage {
  const DiscoverCommentsPage({
    required this.items,
    required this.nextCursor,
    required this.hasMore,
    required this.sort,
  });

  final List<DiscoverComment> items;
  final String? nextCursor;
  final bool hasMore;
  final DiscoverCommentSort sort;

  factory DiscoverCommentsPage.fromJson(Map<String, dynamic> json) {
    final payload = _record(json['data']) ?? json;
    final rawItems = _list(payload['items']) ?? const [];
    final sort = _commentSort(_string(payload['sort']));

    return DiscoverCommentsPage(
      items: rawItems
          .map(DiscoverComment.fromJson)
          .whereType<DiscoverComment>()
          .toList(),
      nextCursor: _string(payload['nextCursor']),
      hasMore:
          _bool(payload['hasMore']) ?? (_string(payload['nextCursor']) != null),
      sort: sort,
    );
  }
}

class DiscoverCommentRepliesPage {
  const DiscoverCommentRepliesPage({
    required this.items,
    required this.nextCursor,
    required this.hasMore,
  });

  final List<DiscoverComment> items;
  final String? nextCursor;
  final bool hasMore;

  factory DiscoverCommentRepliesPage.fromJson(Map<String, dynamic> json) {
    final payload = _record(json['data']) ?? json;
    final rawItems = _list(payload['items']) ?? const [];

    return DiscoverCommentRepliesPage(
      items: rawItems
          .map(DiscoverComment.fromJson)
          .whereType<DiscoverComment>()
          .toList(),
      nextCursor: _string(payload['nextCursor']),
      hasMore:
          _bool(payload['hasMore']) ?? (_string(payload['nextCursor']) != null),
    );
  }
}

class DiscoverComment {
  const DiscoverComment({
    required this.id,
    required this.postId,
    required this.rootId,
    required this.depth,
    required this.authorId,
    required this.authorName,
    required this.authorHandle,
    required this.authorRoleLabel,
    required this.body,
    required this.isEdited,
    required this.isDeleted,
    required this.likeCount,
    required this.replyCount,
    required this.viewerHasLiked,
    required this.createdAtLabel,
    required this.replies,
    this.parentId,
    this.authorAvatarUrl,
  });

  final String id;
  final String postId;
  final String? parentId;
  final String rootId;
  final int depth;
  final String authorId;
  final String authorName;
  final String authorHandle;
  final String? authorAvatarUrl;
  final String authorRoleLabel;
  final String body;
  final bool isEdited;
  final bool isDeleted;
  final int likeCount;
  final int replyCount;
  final bool viewerHasLiked;
  final String createdAtLabel;
  final List<DiscoverComment> replies;

  static DiscoverComment? fromJson(Object? input) {
    final json = _record(input);
    if (json == null) return null;
    final rawReplies = _list(json['replies']) ?? const [];

    return DiscoverComment(
      id: _string(json['id']) ?? '',
      postId: _string(json['postId']) ?? '',
      parentId: _string(json['parentId']),
      rootId: _string(json['rootId']) ?? _string(json['id']) ?? '',
      depth: _count(json['depth'], null),
      authorId: _string(json['authorId']) ?? '',
      authorName: _string(json['authorName']) ?? 'Tierloom member',
      authorHandle: _string(json['authorHandle']) ?? '',
      authorAvatarUrl: _displayUrl([json['authorAvatarUrl']]),
      authorRoleLabel: _string(json['authorRoleLabel']) ?? '',
      body: _string(json['body']) ?? '',
      isEdited: _bool(json['isEdited']) ?? false,
      isDeleted: _bool(json['isDeleted']) ?? false,
      likeCount: _count(json['likeCount'], null),
      replyCount: _count(json['replyCount'], null),
      viewerHasLiked: _bool(json['viewerHasLiked']) ?? false,
      createdAtLabel: _timestampLabel(_string(json['createdAt'])),
      replies: rawReplies
          .map(DiscoverComment.fromJson)
          .whereType<DiscoverComment>()
          .toList(),
    );
  }

  DiscoverComment copyWith({
    String? id,
    String? postId,
    Object? parentId = _sentinel,
    String? rootId,
    int? depth,
    String? authorId,
    String? authorName,
    String? authorHandle,
    Object? authorAvatarUrl = _sentinel,
    String? authorRoleLabel,
    String? body,
    bool? isEdited,
    bool? isDeleted,
    int? likeCount,
    int? replyCount,
    bool? viewerHasLiked,
    String? createdAtLabel,
    List<DiscoverComment>? replies,
  }) {
    return DiscoverComment(
      id: id ?? this.id,
      postId: postId ?? this.postId,
      parentId: parentId == _sentinel ? this.parentId : parentId as String?,
      rootId: rootId ?? this.rootId,
      depth: depth ?? this.depth,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      authorHandle: authorHandle ?? this.authorHandle,
      authorAvatarUrl: authorAvatarUrl == _sentinel
          ? this.authorAvatarUrl
          : authorAvatarUrl as String?,
      authorRoleLabel: authorRoleLabel ?? this.authorRoleLabel,
      body: body ?? this.body,
      isEdited: isEdited ?? this.isEdited,
      isDeleted: isDeleted ?? this.isDeleted,
      likeCount: likeCount ?? this.likeCount,
      replyCount: replyCount ?? this.replyCount,
      viewerHasLiked: viewerHasLiked ?? this.viewerHasLiked,
      createdAtLabel: createdAtLabel ?? this.createdAtLabel,
      replies: replies ?? this.replies,
    );
  }
}

class DiscoverCommentLikeState {
  const DiscoverCommentLikeState({
    required this.id,
    required this.liked,
    required this.likeCount,
  });

  final String id;
  final bool liked;
  final int likeCount;

  factory DiscoverCommentLikeState.fromJson(Map<String, dynamic> json) {
    final payload = _record(json['data']) ?? json;
    return DiscoverCommentLikeState(
      id: _string(payload['id']) ?? '',
      liked: _bool(payload['liked']) ?? false,
      likeCount: _count(payload['likeCount'], null),
    );
  }
}

class DiscoverEngagement {
  const DiscoverEngagement({
    required this.likes,
    required this.comments,
    required this.reposts,
    required this.shares,
    required this.signals,
  });

  final int likes;
  final int comments;
  final int reposts;
  final int shares;
  final int signals;

  factory DiscoverEngagement.fromJson(Map<String, Object?> json) {
    final engagement = _record(json['engagement']);
    return DiscoverEngagement(
      likes: _count(engagement?['likes'], json['likeCount']),
      comments: _count(
        engagement?['comments'],
        json['commentCount'],
        json['comments'],
      ),
      reposts: _count(
        engagement?['reposts'],
        engagement?['echoes'],
        json['repostCount'],
      ),
      shares: _count(engagement?['shares'], json['shareCount']),
      signals: _count(
        engagement?['signals'],
        json['signalCount'],
        json['saveCount'],
      ),
    );
  }
}

enum DiscoverTone { cyan, amber, emerald, violet, rose }

enum DiscoverMediaKind { video, document, announcement, research, photo, text }

const Object _sentinel = Object();

Map<String, Object?>? _record(Object? value) {
  if (value is Map<String, Object?>) return value;
  if (value is Map) {
    return value.map((key, value) => MapEntry('$key', value));
  }
  return null;
}

List<Object?>? _list(Object? value) => value is List ? value : null;

Map<String, String> _headers(Object? value) {
  final record = _record(value);
  if (record == null) return const {};
  return {
    for (final entry in record.entries)
      if (entry.value != null) entry.key: '${entry.value}',
  };
}

String? _string(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

bool? _bool(Object? value) {
  if (value is bool) return value;
  if (value is String) {
    final normalized = value.trim().toLowerCase();
    if (normalized == 'true') return true;
    if (normalized == 'false') return false;
  }
  return null;
}

DiscoverCommentSort _commentSort(String? value) {
  for (final sort in DiscoverCommentSort.values) {
    if (sort.apiValue == value) return sort;
  }
  return DiscoverCommentSort.newest;
}

int _count(Object? first, Object? second, [Object? third]) {
  for (final value in [first, second, third]) {
    if (value is int) return value < 0 ? 0 : value;
    if (value is num) return value < 0 ? 0 : value.truncate();
    if (value is String) {
      final parsed = num.tryParse(value);
      if (parsed != null) return parsed < 0 ? 0 : parsed.truncate();
    }
  }
  return 0;
}

Map<String, Object?>? _richTextJson(Object? value) {
  if (value is String && value.trim().isNotEmpty) {
    try {
      return _richTextJson(jsonDecode(value));
    } on FormatException {
      return null;
    }
  }

  final content = _record(value);
  return _string(content?['type']) == null ? null : content;
}

String _role(Object? value) {
  final normalized = _string(value)?.toUpperCase();
  if (normalized == 'BRAND' || normalized == 'AGENCY') return normalized!;
  return 'CREATOR';
}

String _roleLabel(String role) {
  if (role == 'BRAND') return 'Brand team';
  if (role == 'AGENCY') return 'Agency team';
  return 'Creator';
}

DiscoverTone _tone(Object? value, String role) {
  switch (_string(value)?.toLowerCase()) {
    case 'amber':
      return DiscoverTone.amber;
    case 'emerald':
      return DiscoverTone.emerald;
    case 'violet':
      return DiscoverTone.violet;
    case 'rose':
      return DiscoverTone.rose;
    case 'cyan':
      return DiscoverTone.cyan;
  }

  if (role == 'BRAND') return DiscoverTone.amber;
  if (role == 'AGENCY') return DiscoverTone.violet;
  return DiscoverTone.cyan;
}

DiscoverMediaKind _mediaKind(
  Map<String, Object?> json,
  Map<String, Object?>? media,
) {
  final raw =
      (_string(json['mediaKind']) ??
              _string(json['type']) ??
              _string(json['postType']) ??
              _string(json['contentType']) ??
              _string(media?['kind']) ??
              _string(media?['type']))
          ?.toLowerCase();

  if (raw == null) {
    return _string(json['imageUrl']) != null
        ? DiscoverMediaKind.photo
        : DiscoverMediaKind.text;
  }

  if (raw.contains('video') || raw.contains('ugc') || raw.contains('reel')) {
    return DiscoverMediaKind.video;
  }
  if (raw.contains('photo') ||
      raw.contains('image') ||
      raw.contains('carousel')) {
    return DiscoverMediaKind.photo;
  }
  if (raw.contains('doc') || raw.contains('pdf')) {
    return DiscoverMediaKind.document;
  }
  if (raw.contains('announce') || raw.contains('opportun')) {
    return DiscoverMediaKind.announcement;
  }
  if (raw.contains('research') || raw.contains('insight')) {
    return DiscoverMediaKind.research;
  }
  return DiscoverMediaKind.text;
}

String _formatLabel(DiscoverMediaKind mediaKind) {
  switch (mediaKind) {
    case DiscoverMediaKind.video:
      return 'Video post';
    case DiscoverMediaKind.photo:
      return 'Image post';
    case DiscoverMediaKind.document:
      return 'Document';
    case DiscoverMediaKind.announcement:
      return 'Announcement';
    case DiscoverMediaKind.research:
      return 'Research';
    case DiscoverMediaKind.text:
      return 'Post';
  }
}

bool _viewerBool(
  Map<String, Object?> json,
  String stateKey,
  String fallbackKey,
) {
  final viewerState = _record(json['viewerState']);
  final viewer = _record(json['viewer']);
  return _bool(viewerState?[stateKey]) ??
      _bool(
        viewerState?['is${stateKey[0].toUpperCase()}${stateKey.substring(1)}'],
      ) ??
      _bool(viewer?[stateKey]) ??
      _bool(
        viewer?['is${stateKey[0].toUpperCase()}${stateKey.substring(1)}'],
      ) ??
      _bool(json[fallbackKey]) ??
      _bool(json[stateKey]) ??
      false;
}

String? _displayUrl(List<Object?> values) {
  for (final value in values) {
    final url = _string(value);
    if (url == null) continue;
    return url.replaceFirst(RegExp(r'[?#].*$'), '');
  }
  return null;
}

String _timestampLabel(String? value) {
  if (value == null) return 'Just now';
  final date = DateTime.tryParse(value);
  if (date == null) return 'Just now';

  final diff = DateTime.now().difference(date.toLocal());
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} minutes ago';
  if (diff.inHours < 24) return '${diff.inHours} hours ago';
  if (diff.inDays < 7) return '${diff.inDays} days ago';
  if (diff.inDays < 30) return '${(diff.inDays / 7).floor()} weeks ago';
  if (diff.inDays < 365) return '${(diff.inDays / 30).floor()} months ago';
  return '${(diff.inDays / 365).floor()} years ago';
}

String _plainTextFromTiptap(
  Map<String, Object?>? content,
  String fallbackText,
) {
  if (content == null) return fallbackText;
  final buffer = StringBuffer();

  void walk(Object? node) {
    if (node is List) {
      for (final child in node) {
        walk(child);
      }
      return;
    }

    final record = _record(node);
    if (record == null) return;
    if (record['type'] == 'text') buffer.write(_string(record['text']) ?? '');
    if (record['type'] == 'hardBreak') buffer.write('\n');
    walk(record['content']);
    if (record['type'] == 'paragraph') buffer.write('\n');
  }

  walk(content['content']);
  return buffer.toString().trim();
}
