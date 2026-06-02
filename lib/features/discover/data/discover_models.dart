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
    this.actorAvatarUrl,
    this.mediaUrl,
    this.previewImageUrl,
  });

  final String id;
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

  bool get shouldClampBody => _plainTextFromTiptap(bodyJson, body).length > 90;

  static DiscoverPost? fromJson(Object? input, int index) {
    final json = _record(input);
    if (json == null) return null;

    final author = _record(json['author']);
    final media = _record(json['media']);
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

Map<String, Object?>? _record(Object? value) {
  if (value is Map<String, Object?>) return value;
  if (value is Map) {
    return value.map((key, value) => MapEntry('$key', value));
  }
  return null;
}

List<Object?>? _list(Object? value) => value is List ? value : null;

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
