enum GlobalSearchType {
  posts('posts', 'Posts'),
  creators('creators', 'Creators'),
  campaigns('campaigns', 'Campaigns'),
  brands('brands', 'Brands');

  const GlobalSearchType(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static GlobalSearchType fromApiValue(Object? value) {
    final raw = value?.toString().trim().toLowerCase();
    if (raw == 'people' || raw == 'creators') return creators;
    if (raw == 'campaigns') return campaigns;
    if (raw == 'brands') return brands;
    return posts;
  }
}

class GlobalSearchCounts {
  const GlobalSearchCounts({
    required this.posts,
    required this.creators,
    required this.campaigns,
    required this.brands,
  });

  const GlobalSearchCounts.empty()
    : posts = 0,
      creators = 0,
      campaigns = 0,
      brands = 0;

  final int posts;
  final int creators;
  final int campaigns;
  final int brands;

  int countFor(GlobalSearchType type) {
    switch (type) {
      case GlobalSearchType.posts:
        return posts;
      case GlobalSearchType.creators:
        return creators;
      case GlobalSearchType.campaigns:
        return campaigns;
      case GlobalSearchType.brands:
        return brands;
    }
  }

  factory GlobalSearchCounts.fromJson(Object? input) {
    final json = _record(input);
    if (json == null) return const GlobalSearchCounts.empty();

    return GlobalSearchCounts(
      posts: _int(json['posts']),
      creators: _int(json['creators']),
      campaigns: _int(json['campaigns']),
      brands: _int(json['brands']),
    );
  }
}

class GlobalSearchPage {
  const GlobalSearchPage({
    required this.type,
    required this.query,
    required this.counts,
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
    required this.results,
  });

  const GlobalSearchPage.empty({
    this.type = GlobalSearchType.posts,
    this.query = '',
  }) : counts = const GlobalSearchCounts.empty(),
       total = 0,
       page = 1,
       limit = 20,
       totalPages = 0,
       results = const [];

  final GlobalSearchType type;
  final String query;
  final GlobalSearchCounts counts;
  final int total;
  final int page;
  final int limit;
  final int totalPages;
  final List<GlobalSearchResult> results;

  factory GlobalSearchPage.fromJson(Map<String, dynamic> json) {
    final payload = _record(json['data']) ?? json;
    final rawResults = _list(payload['results']) ?? const [];

    return GlobalSearchPage(
      type: GlobalSearchType.fromApiValue(payload['type']),
      query: _string(payload['query']) ?? '',
      counts: GlobalSearchCounts.fromJson(payload['counts']),
      total: _int(payload['total']),
      page: _int(payload['page'], fallback: 1),
      limit: _int(payload['limit'], fallback: 20),
      totalPages: _int(payload['totalPages']),
      results: rawResults
          .map(GlobalSearchResult.fromJson)
          .whereType<GlobalSearchResult>()
          .toList(growable: false),
    );
  }
}

class GlobalSearchResult {
  const GlobalSearchResult({
    required this.type,
    required this.id,
    required this.title,
    required this.snippet,
    required this.score,
    required this.entity,
  });

  final GlobalSearchType type;
  final String id;
  final String title;
  final String? snippet;
  final num score;
  final Map<String, Object?> entity;

  factory GlobalSearchResult.fromJson(Object? input) {
    final json = _record(input);
    if (json == null) {
      throw const FormatException('Search result was not an object.');
    }

    return GlobalSearchResult(
      type: GlobalSearchType.fromApiValue(json['type']),
      id: _string(json['id']) ?? '',
      title: _string(json['title']) ?? 'Untitled',
      snippet: _string(json['snippet']),
      score: _num(json['score']),
      entity: _record(json['entity']) ?? const {},
    );
  }

  String? get avatarUrl {
    final author = _record(entity['author']);
    return _string(entity['avatarUrl']) ??
        _string(entity['logoUrl']) ??
        _string(author?['avatarUrl']) ??
        _string(entity['brandLogoUrl']);
  }

  String get displayName {
    final author = _record(entity['author']);
    return _string(entity['companyName']) ??
        [_string(entity['firstName']), _string(entity['lastName'])]
            .whereType<String>()
            .where((part) => part.isNotEmpty)
            .join(' ')
            .trim()
            .ifEmpty(null) ??
        _string(author?['brandName']) ??
        [_string(author?['firstName']), _string(author?['lastName'])]
            .whereType<String>()
            .where((part) => part.isNotEmpty)
            .join(' ')
            .trim()
            .ifEmpty(null) ??
        title;
  }

  String? get username => _string(entity['username']);

  String? get authorUsername {
    final author = _record(entity['author']);
    return _string(author?['username']);
  }

  String? get authorId {
    final author = _record(entity['author']);
    return _string(author?['id']) ?? _string(author?['userId']);
  }
}

Map<String, Object?>? _record(Object? value) {
  if (value is Map<String, Object?>) return value;
  if (value is Map) {
    return value.map((key, value) => MapEntry(key.toString(), value));
  }
  return null;
}

List<Object?>? _list(Object? value) {
  if (value is List) return value;
  return null;
}

String? _string(Object? value) {
  if (value is String) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  return null;
}

int _int(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

num _num(Object? value) {
  if (value is num) return value;
  if (value is String) return num.tryParse(value) ?? 0;
  return 0;
}

extension on String {
  String? ifEmpty(String? fallback) => isEmpty ? fallback : this;
}
