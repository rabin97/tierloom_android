import 'package:flutter_test/flutter_test.dart';
import 'package:tierloom_android/core/network/api_client.dart';
import 'package:tierloom_android/features/auth/data/auth_models.dart';
import 'package:tierloom_android/features/auth/data/auth_session_store.dart';
import 'package:tierloom_android/features/profile/data/profile_api_service.dart';
import 'package:tierloom_android/features/profile/data/profile_models.dart';

void main() {
  tearDown(authSessionStore.clear);

  test(
    'fetchCurrentCreatorProfile uses creator endpoint for creator users',
    () async {
      authSessionStore.setSession(_creatorSession);
      final client = _ValueApiClient({
        'data': {
          'profile': {
            'displayName': 'Creator API',
            'headline': 'Creator profile',
          },
        },
      });
      final service = ProfileApiService(client: client);

      final profile = await service.fetchCurrentCreatorProfile();

      expect(client.requestedPath, 'influencer/me');
      expect(client.requestedToken, 'creator-token');
      expect(profile.displayName, 'Creator API');
    },
  );

  test(
    'fetchCurrentCreatorProfile uses user profile for brand users',
    () async {
      authSessionStore.setSession(_brandSession);
      final client = _ValueApiClient({
        'data': {
          'id': 'brand-user-1',
          'username': 'lunera_beauty',
          'systemRole': 'BRAND',
          'brandProfile': {
            'id': 'brand-1',
            'companyName': 'Lunera Beauty',
            'tagline': 'Science-backed skincare.',
            'description': 'Modern self-care for creators.',
            'country': 'India',
          },
        },
      });
      final service = ProfileApiService(client: client);

      final profile = await service.fetchCurrentCreatorProfile();

      expect(client.requestedPath, 'user/me');
      expect(client.requestedToken, 'brand-token');
      expect(profile.profileId, 'brand-1');
      expect(profile.userId, 'brand-user-1');
      expect(profile.profileType, 'BRAND');
      expect(profile.displayName, 'Lunera Beauty');
      expect(profile.headline, 'Science-backed skincare.');
      expect(profile.bio, 'Modern self-care for creators.');
      expect(profile.username, 'lunera_beauty');
    },
  );

  test('profile fallback contains no previous-user sample data', () {
    final fallback = ProfileHeroData.fallback();

    expect(fallback.fullName, 'Tierloom profile');
    expect(fallback.coverUrl, isEmpty);
    expect(fallback.avatarUrl, isEmpty);
    expect(fallback.headline, isEmpty);
    expect(fallback.bio, isEmpty);
    expect(fallback.location, isEmpty);
    expect(fallback.languages, isEmpty);
  });

  test('auth user parses brand logo from the session payload', () {
    final user = AuthUser.fromJson({
      'id': 'brand-user-1',
      'email': 'brand@example.com',
      'username': 'lunera_beauty',
      'firstName': 'Lunera',
      'lastName': 'Beauty',
      'systemRole': 'BRAND',
      'subscriptionTier': 'FREE',
      'brandProfile': {
        'id': 'brand-1',
        'workspaceId': 'workspace-1',
        'companyName': 'Lunera Beauty',
        'logoUrl': 'https://example.com/lunera-logo.png',
      },
    });

    expect(user.avatarUrl, 'https://example.com/lunera-logo.png');
    expect(user.brandProfile?.logoUrl, 'https://example.com/lunera-logo.png');
    expect(user.brandProfile?.companyName, 'Lunera Beauty');
  });

  test('profile details parses server viewer ownership context', () {
    final profile = CreatorProfileDetails.fromJson({
      'profileType': 'BRAND',
      'user': {
        'id': 'brand-user-1',
        'username': 'lunera_beauty',
        'systemRole': 'BRAND',
      },
      'profile': {'id': 'brand-1', 'companyName': 'Lunera Beauty'},
      'viewerContext': {
        'isOwnProfile': true,
        'isFollowing': false,
        'isSaved': false,
      },
    });

    expect(profile.profileId, 'brand-1');
    expect(profile.userId, 'brand-user-1');
    expect(profile.username, 'lunera_beauty');
    expect(profile.isOwnProfile, isTrue);
  });
}

class _ValueApiClient extends ApiClient {
  _ValueApiClient(this.value);

  final Map<String, dynamic> value;
  String? requestedPath;
  String? requestedToken;

  @override
  void close() {}

  @override
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String?> queryParameters = const {},
    String? bearerToken,
  }) async {
    requestedPath = path;
    requestedToken = bearerToken;
    return value;
  }
}

const _creatorSession = AuthSession(
  accessToken: 'creator-token',
  refreshToken: 'creator-refresh-token',
  user: AuthUser(
    id: 'creator-user-1',
    email: 'creator@example.com',
    username: 'creator_user',
    firstName: 'Creator',
    lastName: 'User',
    systemRole: SystemRole.creator,
    subscriptionTier: SubscriptionTier.free,
  ),
);

const _brandSession = AuthSession(
  accessToken: 'brand-token',
  refreshToken: 'brand-refresh-token',
  user: AuthUser(
    id: 'brand-user-1',
    email: 'brand@example.com',
    username: 'lunera_beauty',
    firstName: 'Lunera',
    lastName: 'Beauty',
    systemRole: SystemRole.brand,
    subscriptionTier: SubscriptionTier.free,
    brandProfile: BrandProfileClaim(
      id: 'brand-1',
      workspaceId: 'workspace-1',
      companyName: 'Lunera Beauty',
    ),
  ),
);
