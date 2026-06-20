import 'dart:async';
import 'dart:io';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/authenticated_api_client.dart';
import '../../auth/data/auth_session_store.dart';
import '../../discover/data/discover_models.dart';
import 'profile_models.dart';

abstract class ProfileRepository {
  Future<CreatorProfileDetails> fetchCurrentCreatorProfile();

  Future<CreatorProfileDetails> fetchPublicProfile({
    String? username,
    String? profileId,
    String? profileType,
  });

  void close();
}

abstract class ProfileAccountMetricsRepository {
  Future<ProfileViewState> fetchCurrentProfileViewState();

  void close();
}

class ProfileApiService implements ProfileRepository {
  ProfileApiService({ApiClient? client}) : _client = client ?? authenticatedApiClient();

  final ApiClient _client;

  @override
  void close() => _client.close();

  @override
  Future<CreatorProfileDetails> fetchCurrentCreatorProfile() async {
    final sessionAccountKey = authSessionStore.accountKey;
    final sessionUser = authSessionStore.user;
    final token = _accessToken;
    final path = _currentProfilePathFor(sessionUser);
    final response = await _authorizedRequest(
      () => _client.getJson(path, bearerToken: token),
    );
    if (authSessionStore.accountKey != sessionAccountKey) {
      throw const ApiException('The signed-in account changed.');
    }
    return CreatorProfileDetails.fromJson(
      _withSessionUserFallback(response, sessionUser),
    );
  }

  @override
  Future<CreatorProfileDetails> fetchPublicProfile({
    String? username,
    String? profileId,
    String? profileType,
  }) async {
    final handle = _profileLookupKey(username, profileId);
    if (handle == null) {
      throw const ApiException('Profile not found.');
    }

    try {
      final response = await _authorizedRequest(
        () => _client.getJson(
          'profiles/${Uri.encodeComponent(handle)}',
          bearerToken: authSessionStore.accessToken,
        ),
      );
      return CreatorProfileDetails.fromJson(response);
    } on ApiException catch (error) {
      final isCreator = profileType?.trim().toUpperCase() != 'BRAND';
      final creatorHandle = _cleanProfileHandle(username);
      if (isCreator && creatorHandle != null) {
        final response = await _authorizedRequest(
          () => _client.getJson(
            'influencer/public/${Uri.encodeComponent(creatorHandle)}',
            bearerToken: authSessionStore.accessToken,
          ),
        );
        return CreatorProfileDetails.fromJson(response);
      }
      throw ApiException(
        error.statusCode == 404
            ? 'Profile not found.'
            : 'The public profile could not be loaded.',
        statusCode: error.statusCode,
      );
    }
  }

  String get _accessToken {
    final token = authSessionStore.accessToken;
    if (token == null || token.isEmpty) {
      throw const ApiException('Please sign in to load your profile.');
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
      throw const ApiException('The profile response could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }
}

class ProfileAccountMetricsApiService
    implements ProfileAccountMetricsRepository {
  ProfileAccountMetricsApiService({ApiClient? client})
    : _client = client ?? authenticatedApiClient();

  final ApiClient _client;

  @override
  void close() => _client.close();

  @override
  Future<ProfileViewState> fetchCurrentProfileViewState() async {
    final response = await _authorizedRequest(
      () => _client.getJson('user/me', bearerToken: _accessToken),
    );
    return ProfileViewState.fromJson(response);
  }

  String get _accessToken {
    final token = authSessionStore.accessToken;
    if (token == null || token.isEmpty) {
      throw const ApiException('Please sign in to load profile statistics.');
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
      throw const ApiException('The profile statistics could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }
}

String _currentProfilePathFor(AuthUser? user) {
  switch (user?.systemRole) {
    case SystemRole.brand:
    case SystemRole.agency:
    case SystemRole.admin:
    case SystemRole.moderator:
      return 'user/me';
    case SystemRole.creator:
    case null:
      return 'influencer/me';
  }
}

Map<String, dynamic> _withSessionUserFallback(
  Map<String, dynamic> response,
  AuthUser? user,
) {
  if (user == null) return response;
  final sessionUserJson = user.toJson();
  final data = response['data'];
  if (data is Map<String, dynamic>) {
    return {...response, 'data': _mergeUserRecords(sessionUserJson, data)};
  }
  return _mergeUserRecords(sessionUserJson, response);
}

Map<String, dynamic> _mergeUserRecords(
  Map<String, dynamic> fallback,
  Map<String, dynamic> primary,
) {
  return {
    ...fallback,
    ...primary,
    if (fallback['creatorProfile'] is Map || primary['creatorProfile'] is Map)
      'creatorProfile': {
        ...?_jsonRecord(fallback['creatorProfile']),
        ...?_jsonRecord(primary['creatorProfile']),
      },
    if (fallback['brandProfile'] is Map || primary['brandProfile'] is Map)
      'brandProfile': {
        ...?_jsonRecord(fallback['brandProfile']),
        ...?_jsonRecord(primary['brandProfile']),
      },
    if (fallback['agencyProfile'] is Map || primary['agencyProfile'] is Map)
      'agencyProfile': {
        ...?_jsonRecord(fallback['agencyProfile']),
        ...?_jsonRecord(primary['agencyProfile']),
      },
  };
}

Map<String, dynamic>? _jsonRecord(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : null;

String? _profileLookupKey(String? username, String? profileId) =>
    _cleanProfileHandle(username) ?? _cleanProfileHandle(profileId);

String? _cleanProfileHandle(String? value) {
  final cleaned = value?.trim().replaceFirst(RegExp(r'^@'), '');
  return cleaned == null || cleaned.isEmpty ? null : cleaned;
}

abstract class ProfileActivityRepository {
  Future<DiscoverFeedPage> fetchRecentActivity({
    required String username,
    int limit = 4,
  });

  void close();
}

class ProfileActivityApiService implements ProfileActivityRepository {
  ProfileActivityApiService({ApiClient? client})
    : _client = client ?? authenticatedApiClient();

  final ApiClient _client;

  @override
  void close() => _client.close();

  @override
  Future<DiscoverFeedPage> fetchRecentActivity({
    required String username,
    int limit = 4,
  }) async {
    final handle = username.trim().replaceFirst(RegExp(r'^@'), '');
    if (handle.isEmpty) {
      return const DiscoverFeedPage(
        posts: [],
        nextCursor: null,
        hasMore: false,
      );
    }

    final response = await _authorizedRequest(
      () => _client.getJson(
        'discovery/feed',
        queryParameters: {'limit': '$limit', 'actorHandle': handle},
        bearerToken: _accessToken,
      ),
    );
    return DiscoverFeedPage.fromJson(response);
  }

  String get _accessToken {
    final token = authSessionStore.accessToken;
    if (token == null || token.isEmpty) {
      throw const ApiException('Please sign in to load recent activity.');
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
      throw const ApiException('The activity response could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }
}

abstract class ProfileServicesRepository {
  Future<List<CreatorServicePackage>> fetchServicePackages();

  Future<void> saveServicePackages({
    required List<CreatorServicePackage> previous,
    required List<CreatorServicePackage> next,
  });

  void close();
}

abstract class ProfileToolkitRepository {
  Future<List<String>> fetchToolkitSkills();

  void close();
}

class ProfileToolkitApiService implements ProfileToolkitRepository {
  ProfileToolkitApiService({ApiClient? client})
    : _client = client ?? authenticatedApiClient();

  final ApiClient _client;

  @override
  void close() => _client.close();

  @override
  Future<List<String>> fetchToolkitSkills() async {
    final response = await _authorizedRequest(
      () => _client.getJson('influencer/me/toolkit', bearerToken: _accessToken),
    );
    final payload = response['data'];
    if (payload is Map<String, dynamic>) {
      return _cleanStrings(payload['skills']);
    }
    return const [];
  }

  String get _accessToken {
    final token = authSessionStore.accessToken;
    if (token == null || token.isEmpty) {
      throw const ApiException('Please sign in to load your toolkit.');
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
      throw const ApiException('The toolkit response could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }
}

class ProfileServicesApiService implements ProfileServicesRepository {
  ProfileServicesApiService({ApiClient? client})
    : _client = client ?? authenticatedApiClient();

  final ApiClient _client;

  @override
  void close() => _client.close();

  @override
  Future<List<CreatorServicePackage>> fetchServicePackages() async {
    final response = await _authorizedRequest(
      () =>
          _client.getJson('influencer/me/services', bearerToken: _accessToken),
    );
    final payload = response['data'];
    final items = payload is List ? payload : const [];
    return items
        .whereType<Map>()
        .map(
          (item) =>
              CreatorServicePackage.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList(growable: false);
  }

  @override
  Future<void> saveServicePackages({
    required List<CreatorServicePackage> previous,
    required List<CreatorServicePackage> next,
  }) async {
    final normalizedNext = _normalizeServices(next);
    final previousById = {
      for (final service in previous)
        if (!service.isLocal) service.id: service,
    };
    final nextIds = normalizedNext
        .where((service) => !service.isLocal)
        .map((service) => service.id)
        .toSet();

    for (var i = 0; i < normalizedNext.length; i++) {
      final service = normalizedNext[i];
      final payload = service.toPayload(sortOrder: i);
      if (previousById.containsKey(service.id)) {
        await _authorizedRequest(
          () => _client.patchJson(
            'influencer/me/services/${service.id}',
            body: payload,
            bearerToken: _accessToken,
          ),
        );
      } else {
        await _authorizedRequest(
          () => _client.postJson(
            'influencer/me/services',
            body: payload,
            bearerToken: _accessToken,
          ),
        );
      }
    }

    for (final service in previous) {
      if (!service.isLocal && !nextIds.contains(service.id)) {
        await _authorizedRequest(
          () => _client.deleteJson(
            'influencer/me/services/${service.id}',
            bearerToken: _accessToken,
          ),
        );
      }
    }
  }

  String get _accessToken {
    final token = authSessionStore.accessToken;
    if (token == null || token.isEmpty) {
      throw const ApiException('Please sign in to manage service packages.');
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
      throw const ApiException('The services response could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }
}

abstract class ProfileProofRepository {
  Future<List<CreatorWorkHighlight>> fetchWorkHighlights();

  Future<void> saveWorkHighlights({
    required List<CreatorWorkHighlight> previous,
    required List<CreatorWorkHighlight> next,
  });

  void close();
}

class ProfileProofApiService implements ProfileProofRepository {
  ProfileProofApiService({ApiClient? client}) : _client = client ?? authenticatedApiClient();

  final ApiClient _client;

  @override
  void close() => _client.close();

  @override
  Future<List<CreatorWorkHighlight>> fetchWorkHighlights() async {
    final response = await _authorizedRequest(
      () => _client.getJson(
        'influencer/me/work-highlights',
        bearerToken: _accessToken,
      ),
    );
    final payload = response['data'];
    final items = payload is List ? payload : const [];
    return items
        .whereType<Map>()
        .map(
          (item) =>
              CreatorWorkHighlight.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList(growable: false);
  }

  @override
  Future<void> saveWorkHighlights({
    required List<CreatorWorkHighlight> previous,
    required List<CreatorWorkHighlight> next,
  }) async {
    final normalizedNext = _normalizeProofItems(next);
    final previousById = {
      for (final item in previous)
        if (!item.isLocal) item.id: item,
    };
    final nextIds = normalizedNext
        .where((item) => !item.isLocal)
        .map((item) => item.id)
        .toSet();

    for (var i = 0; i < normalizedNext.length; i++) {
      final item = normalizedNext[i];
      final payload = item.toPayload(sortOrder: i);
      if (previousById.containsKey(item.id)) {
        await _authorizedRequest(
          () => _client.patchJson(
            'influencer/me/work-highlights/${item.id}',
            body: payload,
            bearerToken: _accessToken,
          ),
        );
      } else {
        await _authorizedRequest(
          () => _client.postJson(
            'influencer/me/work-highlights',
            body: payload,
            bearerToken: _accessToken,
          ),
        );
      }
    }

    for (final item in previous) {
      if (!item.isLocal && !nextIds.contains(item.id)) {
        await _authorizedRequest(
          () => _client.deleteJson(
            'influencer/me/work-highlights/${item.id}',
            bearerToken: _accessToken,
          ),
        );
      }
    }
  }

  String get _accessToken {
    final token = authSessionStore.accessToken;
    if (token == null || token.isEmpty) {
      throw const ApiException('Please sign in to manage proof cases.');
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
      throw const ApiException('The proof cases response could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }
}

List<CreatorServicePackage> _normalizeServices(
  List<CreatorServicePackage> services,
) {
  return services
      .map(
        (service) => service.copyWith(
          name: service.name.trim(),
          duration: service.duration.trim(),
          price: service.price.trim(),
          iconKey: service.iconKey.trim().isEmpty
              ? 'briefcase'
              : service.iconKey.trim(),
          features: service.features
              .map((feature) => feature.trim())
              .where((feature) => feature.isNotEmpty)
              .toSet()
              .toList(),
        ),
      )
      .where(
        (service) =>
            service.name.isNotEmpty &&
            service.duration.isNotEmpty &&
            service.price.isNotEmpty,
      )
      .toList(growable: false);
}

List<CreatorWorkHighlight> _normalizeProofItems(
  List<CreatorWorkHighlight> items,
) {
  return items
      .map(
        (item) => item.copyWith(
          title: item.title.trim(),
          client: item.client.trim(),
          platform: item.platform.trim(),
          summary: item.summary.trim(),
          result: item.result.trim(),
          coverUrl: item.coverUrl.trim(),
          tags: item.tags
              .map((tag) => tag.trim())
              .where((tag) => tag.isNotEmpty)
              .toSet()
              .take(12)
              .toList(),
        ),
      )
      .where((item) => item.title.isNotEmpty && item.summary.isNotEmpty)
      .toList(growable: false);
}

List<String> _cleanStrings(Object? value) {
  if (value is! List) return const [];
  return value
      .map((item) => item is String ? item.trim() : item?.toString().trim())
      .whereType<String>()
      .where((item) => item.isNotEmpty)
      .toSet()
      .toList(growable: false);
}
