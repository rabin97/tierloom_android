import 'package:flutter_test/flutter_test.dart';
import 'package:tierloom_android/core/network/api_client.dart';
import 'package:tierloom_android/features/auth/data/auth_models.dart';
import 'package:tierloom_android/features/auth/data/auth_session_store.dart';
import 'package:tierloom_android/features/workspace/data/workspace_api_service.dart';

void main() {
  tearDown(authSessionStore.clear);

  test('fetchWorkspaceCampaigns accepts a top-level campaign array', () async {
    authSessionStore.setSession(_brandSession);
    final client = _ValueApiClient([_campaignJson]);
    final service = WorkspaceApiService(client: client);

    final campaigns = await service.fetchWorkspaceCampaigns('workspace-1');

    expect(client.requestedPath, 'campaigns/workspace/workspace-1');
    expect(client.requestedToken, 'access-token');
    expect(campaigns, hasLength(1));
    expect(campaigns.single.id, 'campaign-1');
    expect(campaigns.single.title, 'GlowLab reel launch');
  });

  test('fetchWorkspaceCampaigns accepts nested data envelopes', () async {
    authSessionStore.setSession(_brandSession);
    final client = _ValueApiClient({
      'data': {
        'items': [_campaignJson],
      },
    });
    final service = WorkspaceApiService(client: client);

    final campaigns = await service.fetchWorkspaceCampaigns('workspace-1');

    expect(campaigns, hasLength(1));
    expect(campaigns.single.brand, 'GlowLab');
  });

  test(
    'fetchWorkspaceCampaign loads a campaign detail from the server',
    () async {
      authSessionStore.setSession(_brandSession);
      final client = _ValueApiClient({'data': _campaignJson});
      final service = WorkspaceApiService(client: client);

      final campaign = await service.fetchWorkspaceCampaign('campaign-1');

      expect(client.requestedPath, 'campaigns/campaign-1');
      expect(client.requestedToken, 'access-token');
      expect(campaign.id, 'campaign-1');
      expect(campaign.title, 'GlowLab reel launch');
    },
  );

  test('fetchCampaignApplications loads real creator applications', () async {
    authSessionStore.setSession(_brandSession);
    final client = _ValueApiClient({
      'data': [_applicationJson],
    });
    final service = WorkspaceApiService(client: client);

    final applications = await service.fetchCampaignApplications('campaign-1');

    expect(client.requestedPath, 'campaigns/campaign-1/applications');
    expect(client.requestedToken, 'access-token');
    expect(applications, hasLength(1));
    expect(applications.single.creatorName, 'Asha Creator');
    expect(applications.single.creatorHandle, '@asha_creator');
    expect(applications.single.status, 'PENDING');
    expect(applications.single.followersCount, 12500);
  });
}

class _ValueApiClient extends ApiClient {
  _ValueApiClient(this.value);

  final Object? value;
  String? requestedPath;
  String? requestedToken;

  @override
  void close() {}

  @override
  Future<Object?> getJsonValue(
    String path, {
    Map<String, String?> queryParameters = const {},
    String? bearerToken,
  }) async {
    requestedPath = path;
    requestedToken = bearerToken;
    return value;
  }

  @override
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String?> queryParameters = const {},
    String? bearerToken,
  }) async {
    requestedPath = path;
    requestedToken = bearerToken;
    return Map<String, dynamic>.from(value as Map);
  }
}

const _brandSession = AuthSession(
  accessToken: 'access-token',
  refreshToken: 'refresh-token',
  user: AuthUser(
    id: 'brand-user-1',
    email: 'brand@example.com',
    username: 'glowlab',
    firstName: 'Glow',
    lastName: 'Lab',
    systemRole: SystemRole.brand,
    subscriptionTier: SubscriptionTier.free,
    brandProfile: BrandProfileClaim(
      id: 'brand-1',
      workspaceId: 'workspace-1',
      companyName: 'GlowLab',
    ),
  ),
);

final _campaignJson = <String, Object?>{
  'id': 'campaign-1',
  'title': 'GlowLab reel launch',
  'slug': 'glowlab-reel-launch',
  'description': 'Create a warm launch reel for a skincare drop.',
  'status': 'OPEN',
  'type': 'UGC',
  'brandProfile': {'companyName': 'GlowLab', 'username': 'glowlab'},
  'currency': 'INR',
  'budgetMin': 8000,
  'budgetMax': 12000,
  'maxCreators': 2,
  'applicationCount': 0,
  'requiredNiches': ['BEAUTY'],
  'targetCountries': ['India'],
  'targetPlatforms': ['INSTAGRAM'],
  'requiredContentTypes': ['REELS'],
  'requiredLanguages': ['English'],
  'isPublic': true,
  'createdAt': '2026-06-01T00:00:00.000Z',
  'updatedAt': '2026-06-01T00:00:00.000Z',
};

final _applicationJson = <String, Object?>{
  'id': 'application-1',
  'campaignId': 'campaign-1',
  'creatorProfileId': 'creator-profile-1',
  'pitchMessage': 'I can create a skincare routine reel for this launch.',
  'proposedRate': 9500,
  'currency': 'INR',
  'portfolioUrls': ['https://example.com/work'],
  'status': 'PENDING',
  'createdAt': '2026-06-02T00:00:00.000Z',
  'updatedAt': '2026-06-02T00:00:00.000Z',
  'creatorProfile': {
    'id': 'creator-profile-1',
    'headline': 'Beauty creator',
    'primaryPlatform': 'INSTAGRAM',
    'totalFollowers': 12500,
    'avgEngagementRate': 3.8,
    'avatarUrl': 'https://example.com/avatar.jpg',
    'user': {
      'id': 'user-creator-1',
      'username': 'asha_creator',
      'firstName': 'Asha',
      'lastName': 'Creator',
      'avatarUrl': null,
    },
    'socialProfiles': [
      {
        'platform': 'INSTAGRAM',
        'handle': 'asha_creator',
        'followersCount': 12500,
        'engagementRate': 3.8,
      },
    ],
  },
};
