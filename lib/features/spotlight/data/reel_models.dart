import 'dart:async';
import 'dart:math' as math;

class ReelFeedPage {
  const ReelFeedPage({
    required this.reels,
    required this.nextCursor,
    required this.hasMore,
  });

  final List<SpotlightReel> reels;
  final String? nextCursor;
  final bool hasMore;

  factory ReelFeedPage.fromJson(Map<String, dynamic> json) {
    final payload = _record(json['data']) ?? json;
    final rawItems =
        _list(payload['reels']) ?? _list(payload['items']) ?? const [];

    return ReelFeedPage(
      reels: rawItems.indexed
          .map((entry) => SpotlightReel.fromJson(entry.$2, entry.$1))
          .whereType<SpotlightReel>()
          .toList(),
      nextCursor:
          _string(payload['nextCursor']) ??
          _string(_record(payload['pageInfo'])?['nextCursor']),
      hasMore:
          _bool(payload['hasMore']) ??
          _bool(_record(payload['pageInfo'])?['hasMore']) ??
          (_string(payload['nextCursor']) != null),
    );
  }
}

class SpotlightReel {
  const SpotlightReel({
    required this.id,
    required this.creatorId,
    required this.creator,
    required this.caption,
    this.reelType = 'STANDARD',
    required this.hashtags,
    required this.brandMentions,
    required this.campaignTags,
    this.taggedUsers = const [],
    this.mentionedUsers = const [],
    required this.videoUrl,
    required this.playbackUrl,
    this.thumbnailUrl,
    this.coverImageUrl,
    required this.durationMs,
    this.width,
    this.height,
    this.location,
    this.musicName,
    this.musicArtist,
    this.musicDurationMs,
    this.allowComments = true,
    this.allowLikes = true,
    this.allowShares = true,
    required this.counts,
    required this.viewerHasLiked,
    required this.viewerHasSaved,
    this.publishedAt,
    this.createdAt,
  });

  final String id;
  final String creatorId;
  final ReelCreator creator;
  final String caption;
  final String reelType;
  final List<String> hashtags;
  final List<String> brandMentions;
  final List<String> campaignTags;
  final List<String> taggedUsers;
  final List<String> mentionedUsers;
  final String videoUrl;
  final String playbackUrl;
  final String? thumbnailUrl;
  final String? coverImageUrl;
  final int durationMs;
  final int? width;
  final int? height;
  final String? location;
  final String? musicName;
  final String? musicArtist;
  final int? musicDurationMs;
  final bool allowComments;
  final bool allowLikes;
  final bool allowShares;
  final ReelCounts counts;
  final bool viewerHasLiked;
  final bool viewerHasSaved;
  final DateTime? publishedAt;
  final DateTime? createdAt;

  String get actorName => creator.name;
  String get actorHandle => creator.handle;
  String? get actorAvatarUrl => creator.avatarUrl;
  String get actorRoleLabel => creator.category;
  String get title => caption;
  String get body => caption;
  String get mediaMeta => creator.category;
  String? get previewImageUrl => thumbnailUrl ?? coverImageUrl;
  String get mediaUrl => playbackUrl.isNotEmpty ? playbackUrl : videoUrl;
  String get role => creator.role;
  bool get isImageSpotlight => reelType.toUpperCase() == 'IMAGE';

  double get aspectRatio {
    if (width != null && height != null && width! > 0 && height! > 0) {
      return width! / height!;
    }
    return 9 / 16;
  }

  SpotlightReel copyWith({
    ReelCounts? counts,
    bool? viewerHasLiked,
    bool? viewerHasSaved,
    bool? viewerFollowsCreator,
  }) {
    return SpotlightReel(
      id: id,
      creatorId: creatorId,
      creator: creator.copyWith(viewerFollowsCreator: viewerFollowsCreator),
      caption: caption,
      reelType: reelType,
      hashtags: hashtags,
      brandMentions: brandMentions,
      campaignTags: campaignTags,
      taggedUsers: taggedUsers,
      mentionedUsers: mentionedUsers,
      videoUrl: videoUrl,
      playbackUrl: playbackUrl,
      thumbnailUrl: thumbnailUrl,
      coverImageUrl: coverImageUrl,
      durationMs: durationMs,
      width: width,
      height: height,
      location: location,
      musicName: musicName,
      musicArtist: musicArtist,
      musicDurationMs: musicDurationMs,
      allowComments: allowComments,
      allowLikes: allowLikes,
      allowShares: allowShares,
      counts: counts ?? this.counts,
      viewerHasLiked: viewerHasLiked ?? this.viewerHasLiked,
      viewerHasSaved: viewerHasSaved ?? this.viewerHasSaved,
      publishedAt: publishedAt,
      createdAt: createdAt,
    );
  }

  static SpotlightReel? fromJson(Object? input, int index) {
    final json = _record(input);
    if (json == null) return null;
    final creatorJson = _record(json['creator']);
    final creator = ReelCreator.fromJson(creatorJson);
    final id = _string(json['id']) ?? 'server-reel-${index + 1}';
    final videoUrl = _string(json['videoUrl']) ?? '';
    final playbackUrl = _string(json['playbackUrl']) ?? videoUrl;

    return SpotlightReel(
      id: id,
      creatorId: _string(json['creatorId']) ?? creator.id,
      creator: creator,
      caption: _string(json['caption']) ?? '',
      reelType: _string(json['reelType']) ?? 'STANDARD',
      hashtags: _stringList(json['hashtags']),
      brandMentions: _stringList(json['brandMentions']),
      campaignTags: _stringList(json['campaignTags']),
      taggedUsers: _stringList(json['taggedUsers']),
      mentionedUsers: _stringList(json['mentionedUsers']),
      videoUrl: videoUrl,
      playbackUrl: playbackUrl,
      thumbnailUrl: _string(json['thumbnailUrl']),
      coverImageUrl: _string(json['coverImageUrl']),
      durationMs: _int(json['durationMs']) ?? 0,
      width: _int(json['width']),
      height: _int(json['height']),
      location: _string(json['location']),
      musicName:
          _string(json['musicName']) ??
          _string(_record(json['music'])?['name']),
      musicArtist:
          _string(json['musicArtist']) ??
          _string(_record(json['music'])?['artist']),
      musicDurationMs:
          _int(json['musicDurationMs']) ??
          _int(_record(json['music'])?['durationMs']),
      allowComments:
          _bool(json['allowComments']) ??
          _bool(_record(json['permissions'])?['comments']) ??
          true,
      allowLikes:
          _bool(json['allowLikes']) ??
          _bool(_record(json['permissions'])?['likes']) ??
          true,
      allowShares:
          _bool(json['allowShares']) ??
          _bool(_record(json['permissions'])?['shares']) ??
          true,
      counts: ReelCounts.fromJson(json['counts']),
      viewerHasLiked: _bool(_record(json['viewer'])?['hasLiked']) ?? false,
      viewerHasSaved: _bool(_record(json['viewer'])?['hasSaved']) ?? false,
      publishedAt: _date(json['publishedAt']),
      createdAt: _date(json['createdAt']),
    );
  }
}

class ReelCreator {
  const ReelCreator({
    required this.id,
    required this.name,
    required this.handle,
    this.avatarUrl,
    required this.category,
    required this.isVerified,
    required this.viewerFollowsCreator,
    this.role = 'CREATOR',
  });

  final String id;
  final String name;
  final String handle;
  final String? avatarUrl;
  final String category;
  final bool isVerified;
  final bool viewerFollowsCreator;
  final String role;

  ReelCreator copyWith({bool? viewerFollowsCreator}) {
    return ReelCreator(
      id: id,
      name: name,
      handle: handle,
      avatarUrl: avatarUrl,
      category: category,
      isVerified: isVerified,
      viewerFollowsCreator: viewerFollowsCreator ?? this.viewerFollowsCreator,
      role: role,
    );
  }

  factory ReelCreator.fromJson(Map<String, dynamic>? json) {
    return ReelCreator(
      id: _string(json?['id']) ?? '',
      name: _string(json?['name']) ?? 'Tierloom creator',
      handle: _string(json?['handle']) ?? '@tierloom',
      avatarUrl: _string(json?['avatarUrl']),
      category: _string(json?['category']) ?? 'Creator',
      isVerified: _bool(json?['isVerified']) ?? false,
      viewerFollowsCreator:
          _bool(json?['viewerFollowsCreator']) ??
          _bool(json?['viewerIsFollowing']) ??
          false,
      role: _string(json?['role']) ?? 'CREATOR',
    );
  }
}

class ReelCounts {
  const ReelCounts({
    required this.views,
    required this.likes,
    required this.comments,
    required this.shares,
    required this.saves,
  });

  final int views;
  final int likes;
  final int comments;
  final int shares;
  final int saves;

  ReelCounts copyWith({
    int? views,
    int? likes,
    int? comments,
    int? shares,
    int? saves,
  }) {
    return ReelCounts(
      views: views ?? this.views,
      likes: math.max(0, likes ?? this.likes),
      comments: math.max(0, comments ?? this.comments),
      shares: math.max(0, shares ?? this.shares),
      saves: math.max(0, saves ?? this.saves),
    );
  }

  factory ReelCounts.fromJson(Object? input) {
    final json = _record(input) ?? const {};
    return ReelCounts(
      views: _count(json['views']),
      likes: _count(json['likes']),
      comments: _count(json['comments']),
      shares: _count(json['shares']),
      saves: _count(json['saves']),
    );
  }
}

class ReelToggleState {
  const ReelToggleState({required this.active, required this.count});

  final bool active;
  final int count;

  factory ReelToggleState.likeFromJson(Map<String, dynamic> json) {
    final payload = _record(json['data']) ?? json;
    return ReelToggleState(
      active: _bool(payload['liked']) ?? _bool(payload['active']) ?? false,
      count: _count(payload['likeCount'] ?? payload['count']),
    );
  }

  factory ReelToggleState.saveFromJson(Map<String, dynamic> json) {
    final payload = _record(json['data']) ?? json;
    return ReelToggleState(
      active: _bool(payload['saved']) ?? _bool(payload['active']) ?? false,
      count: _count(payload['saveCount'] ?? payload['count']),
    );
  }
}

class ReelShareState {
  const ReelShareState({required this.shareCount, required this.alreadyShared});

  final int shareCount;
  final bool alreadyShared;

  factory ReelShareState.fromJson(Map<String, dynamic> json) {
    final payload = _record(json['data']) ?? json;
    return ReelShareState(
      shareCount: _count(payload['shareCount']),
      alreadyShared: _bool(payload['alreadyShared']) ?? false,
    );
  }
}

class ReelFollowState {
  const ReelFollowState({required this.creatorId, required this.isFollowing});

  final String creatorId;
  final bool isFollowing;

  factory ReelFollowState.fromJson(Map<String, dynamic> json) {
    final payload = _record(json['data']) ?? json;
    return ReelFollowState(
      creatorId: _string(payload['creatorId']) ?? '',
      isFollowing:
          _bool(payload['isFollowing']) ?? _bool(payload['following']) ?? true,
    );
  }
}

enum ReelPublishStage {
  preparing,
  uploadingVideo,
  uploadingCover,
  publishing,
  success,
}

typedef ReelPublishProgress =
    void Function(ReelPublishStage stage, double? progress);

class ReelCommentsPage {
  const ReelCommentsPage({
    required this.comments,
    required this.nextCursor,
    required this.hasMore,
  });

  final List<ReelComment> comments;
  final String? nextCursor;
  final bool hasMore;

  factory ReelCommentsPage.fromJson(Map<String, dynamic> json) {
    final payload = _record(json['data']) ?? json;
    final rawItems = _list(payload['items']) ?? const [];
    return ReelCommentsPage(
      comments: rawItems
          .map(ReelComment.fromJson)
          .whereType<ReelComment>()
          .toList(),
      nextCursor: _string(payload['nextCursor']),
      hasMore:
          _bool(payload['hasMore']) ?? (_string(payload['nextCursor']) != null),
    );
  }
}

class ReelComment {
  const ReelComment({
    required this.id,
    required this.reelId,
    this.parentId,
    required this.authorId,
    required this.authorName,
    required this.authorHandle,
    this.authorAvatarUrl,
    required this.body,
    required this.likeCount,
    required this.replyCount,
    required this.viewerHasLiked,
    required this.isDeleted,
    required this.replies,
  });

  final String id;
  final String reelId;
  final String? parentId;
  final String authorId;
  final String authorName;
  final String authorHandle;
  final String? authorAvatarUrl;
  final String body;
  final int likeCount;
  final int replyCount;
  final bool viewerHasLiked;
  final bool isDeleted;
  final List<ReelComment> replies;

  ReelComment copyWith({
    int? likeCount,
    int? replyCount,
    bool? viewerHasLiked,
    List<ReelComment>? replies,
  }) {
    return ReelComment(
      id: id,
      reelId: reelId,
      parentId: parentId,
      authorId: authorId,
      authorName: authorName,
      authorHandle: authorHandle,
      authorAvatarUrl: authorAvatarUrl,
      body: body,
      likeCount: likeCount ?? this.likeCount,
      replyCount: replyCount ?? this.replyCount,
      viewerHasLiked: viewerHasLiked ?? this.viewerHasLiked,
      isDeleted: isDeleted,
      replies: replies ?? this.replies,
    );
  }

  static ReelComment? fromJson(Object? input) {
    final json = _record(input);
    if (json == null) return null;
    return ReelComment(
      id: _string(json['id']) ?? '',
      reelId: _string(json['reelId']) ?? '',
      parentId: _string(json['parentId']),
      authorId: _string(json['authorId']) ?? '',
      authorName: _string(json['authorName']) ?? 'Tierloom member',
      authorHandle: _string(json['authorHandle']) ?? '',
      authorAvatarUrl: _string(json['authorAvatarUrl']),
      body: _string(json['body']) ?? '',
      likeCount: _count(json['likeCount']),
      replyCount: _count(json['replyCount']),
      viewerHasLiked: _bool(json['viewerHasLiked']) ?? false,
      isDeleted: _bool(json['isDeleted']) ?? false,
      replies: (_list(json['replies']) ?? const [])
          .map(ReelComment.fromJson)
          .whereType<ReelComment>()
          .toList(),
    );
  }
}

class ReelCommentLikeState {
  const ReelCommentLikeState({required this.liked, required this.likeCount});

  final bool liked;
  final int likeCount;

  factory ReelCommentLikeState.fromJson(Map<String, dynamic> json) {
    final payload = _record(json['data']) ?? json;
    return ReelCommentLikeState(
      liked: _bool(payload['liked']) ?? false,
      likeCount: _count(payload['likeCount']),
    );
  }
}

class ReelCreateDraft {
  const ReelCreateDraft({
    required this.caption,
    required this.attachment,
    this.coverAttachment,
    this.durationMs = 15000,
    this.width,
    this.height,
    this.reelType = 'STANDARD',
    this.visibility = 'PUBLIC',
    this.hashtags = const [],
    this.brandMentions = const [],
    this.campaignTags = const [],
    this.taggedUsers = const [],
    this.mentionedUsers = const [],
    this.location,
    this.musicName,
    this.musicArtist,
    this.musicDurationMs,
    this.allowComments = true,
    this.allowLikes = true,
    this.allowShares = true,
  });

  final String caption;
  final ReelAttachment attachment;
  final ReelAttachment? coverAttachment;
  final int durationMs;
  final int? width;
  final int? height;
  final String reelType;
  final String visibility;
  final List<String> hashtags;
  final List<String> brandMentions;
  final List<String> campaignTags;
  final List<String> taggedUsers;
  final List<String> mentionedUsers;
  final String? location;
  final String? musicName;
  final String? musicArtist;
  final int? musicDurationMs;
  final bool allowComments;
  final bool allowLikes;
  final bool allowShares;
}

class ReelAttachment {
  const ReelAttachment({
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

class ReelPresignedUpload {
  const ReelPresignedUpload({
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

  factory ReelPresignedUpload.fromJson(Map<String, dynamic> json) {
    final payload = _record(json['data']) ?? json;
    final uploadUrl = _string(payload['uploadUrl']);
    if (uploadUrl == null) {
      throw const FormatException('Missing upload URL.');
    }

    return ReelPresignedUpload(
      uploadUrl: Uri.parse(uploadUrl),
      publicUrl: _string(payload['publicUrl']) ?? '',
      key: _string(payload['key']) ?? '',
      method: _string(payload['method']) ?? 'PUT',
      headers: _headers(payload['headers']),
    );
  }
}

Map<String, dynamic>? _record(Object? value) =>
    value is Map<String, dynamic> ? value : null;

List<Object?>? _list(Object? value) => value is List ? value : null;

String? _string(Object? value) {
  if (value is String && value.trim().isNotEmpty) return value.trim();
  return null;
}

int? _int(Object? value) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value);
  return null;
}

int _count(Object? value) => math.max(0, _int(value) ?? 0);

bool? _bool(Object? value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final normalized = value.toLowerCase();
    if (normalized == 'true') return true;
    if (normalized == 'false') return false;
  }
  return null;
}

DateTime? _date(Object? value) {
  final raw = _string(value);
  return raw == null ? null : DateTime.tryParse(raw);
}

List<String> _stringList(Object? value) {
  if (value is! List) return const [];
  return value.map(_string).whereType<String>().toList();
}

Map<String, String> _headers(Object? value) {
  final json = _record(value);
  if (json == null) return const {};
  return {
    for (final entry in json.entries)
      if (entry.value is String) entry.key: entry.value as String,
  };
}
