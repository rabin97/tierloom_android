// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tierloom_android/features/auth/data/auth_models.dart';
import 'package:tierloom_android/features/auth/data/auth_session_store.dart';
import 'package:tierloom_android/features/campaigns/campaigns_screen.dart';
import 'package:tierloom_android/features/campaigns/data/campaign_api_service.dart';
import 'package:tierloom_android/features/campaigns/data/campaign_models.dart';
import 'package:tierloom_android/features/discover/data/discover_api_service.dart';
import 'package:tierloom_android/features/discover/data/discover_models.dart';
import 'package:tierloom_android/features/discover/discover_screen.dart';
import 'package:tierloom_android/features/notifications/data/notification_api_service.dart';
import 'package:tierloom_android/features/notifications/data/notification_models.dart';
import 'package:tierloom_android/features/notifications/notifications_screen.dart';
import 'package:tierloom_android/features/profile/data/profile_api_service.dart';
import 'package:tierloom_android/features/profile/data/profile_models.dart';
import 'package:tierloom_android/features/profile/profile_screen.dart';
import 'package:tierloom_android/main.dart';

void main() {
  testWidgets('Tierloom app shows login screen', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const TierloomApp());

    expect(find.text('Sign in to your account'), findsOneWidget);
    expect(find.text('Sign in to Tierloom'), findsOneWidget);
  });

  testWidgets('Discover screen renders feed content', (
    WidgetTester tester,
  ) async {
    final repository = _FakeDiscoverRepository();

    await tester.pumpWidget(
      MaterialApp(home: DiscoverScreen(feedRepository: repository)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Live creator launch'), findsOneWidget);
    expect(find.text('Ravina Kamboj'), findsOneWidget);
  });

  testWidgets('Campaigns screen renders live campaign feed', (
    WidgetTester tester,
  ) async {
    final repository = _FakeCampaignRepository();

    await tester.pumpWidget(
      MaterialApp(home: CampaignsScreen(repository: repository)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Campaign feed'), findsOneWidget);
    expect(find.text('GlowLab reel launch'), findsOneWidget);
    expect(find.text('Pitch'), findsOneWidget);
  });

  testWidgets('Profile screen renders creator hero from API data', (
    WidgetTester tester,
  ) async {
    final repository = _FakeProfileRepository();
    final activityRepository = _FakeProfileActivityRepository();
    final toolkitRepository = _FakeProfileToolkitRepository();
    final servicesRepository = _FakeProfileServicesRepository();
    final proofRepository = _FakeProfileProofRepository();
    authSessionStore.setSession(
      const AuthSession(
        accessToken: 'access-token',
        refreshToken: 'refresh-token',
        user: AuthUser(
          id: 'user-1',
          email: 'creator@example.com',
          username: 'api_creator',
          firstName: 'API',
          lastName: 'Creator',
          systemRole: SystemRole.creator,
          subscriptionTier: SubscriptionTier.free,
        ),
      ),
    );

    try {
      await tester.pumpWidget(
        MaterialApp(
          home: ProfileScreen(
            repository: repository,
            activityRepository: activityRepository,
            toolkitRepository: toolkitRepository,
            servicesRepository: servicesRepository,
            proofRepository: proofRepository,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Creator hero from API'), findsOneWidget);
      expect(find.text('Mumbai, Maharashtra, India'), findsOneWidget);
      expect(find.text('Micro Creator'), findsOneWidget);
      expect(find.text('12.5K'), findsOneWidget);
      expect(find.text('4.8/5'), findsOneWidget);
      expect(
        find.text('Recent Discover posts from API Creator.'),
        findsOneWidget,
      );
      expect(find.text('Fresh activity from API'), findsOneWidget);
      expect(find.text('Image'), findsNothing);
      expect(find.text('Video'), findsNothing);
      expect(find.text('Toolkit'), findsOneWidget);
      expect(find.text('UGC'), findsOneWidget);
      expect(find.text('Storytelling'), findsOneWidget);
      expect(find.text('Quick Fit'), findsOneWidget);
      expect(find.text('Lifestyle'), findsOneWidget);
      expect(find.text('Reel'), findsOneWidget);
      expect(find.text('Reel launch package'), findsOneWidget);
      expect(find.text('\$500'), findsOneWidget);
      expect(find.text('Script, shoot, and edit'), findsOneWidget);
      expect(find.text('Launch proof case'), findsOneWidget);
      expect(find.text('GlowLab'), findsOneWidget);
      expect(find.text('1.2M views in two weeks'), findsOneWidget);
    } finally {
      authSessionStore.clear();
    }
  });

  testWidgets('Notifications screen renders API notifications', (
    WidgetTester tester,
  ) async {
    final repository = _FakeNotificationRepository();
    authSessionStore.setSession(
      const AuthSession(
        accessToken: 'access-token',
        refreshToken: 'refresh-token',
        user: AuthUser(
          id: 'user-1',
          email: 'creator@example.com',
          username: 'api_creator',
          firstName: 'API',
          lastName: 'Creator',
          systemRole: SystemRole.creator,
          subscriptionTier: SubscriptionTier.free,
        ),
      ),
    );

    try {
      await tester.pumpWidget(
        MaterialApp(home: NotificationsScreen(repository: repository)),
      );
      await tester.pumpAndSettle();

      expect(find.text('1 unread'), findsOneWidget);
      expect(find.text('Welcome to Tierloom Early Beta'), findsOneWidget);
      expect(find.text('SYSTEM'), findsOneWidget);
      expect(find.text('Unread'), findsWidgets);
      expect(find.text('System 1'), findsNothing);

      await tester.tap(find.text('Read all'));
      await tester.pumpAndSettle();

      expect(repository.markAllReadCalls, 1);
      expect(find.text('0 unread'), findsOneWidget);
    } finally {
      authSessionStore.clear();
    }
  });
}

class _FakeDiscoverRepository implements DiscoverFeedRepository {
  @override
  void close() {}

  @override
  Future<DiscoverFeedPage> fetchFeed({String? cursor, int limit = 20}) async {
    return DiscoverFeedPage(
      posts: [
        DiscoverPost(
          id: 'post-1',
          role: 'CREATOR',
          actorName: 'Ravina Kamboj',
          actorHandle: '@ravina',
          actorRoleLabel: 'Creator',
          timestampLabel: 'Just now',
          tone: DiscoverTone.cyan,
          formatLabel: 'Post',
          title: 'Live creator launch',
          body: 'A fresh Discover post from the API.',
          bodyJson: null,
          mediaKind: DiscoverMediaKind.text,
          mediaTitle: 'Live creator launch',
          mediaMeta: '',
          mediaAspectRatio: '',
          engagement: const DiscoverEngagement(
            likes: 3,
            comments: 0,
            reposts: 0,
            shares: 0,
            signals: 0,
          ),
          viewerLiked: false,
          viewerFollowing: false,
        ),
      ],
      nextCursor: null,
      hasMore: false,
    );
  }
}

class _FakeCampaignRepository implements CampaignRepository {
  @override
  void close() {}

  @override
  Future<CampaignRecord> fetchCampaign(String id) async => _campaign;

  @override
  Future<CampaignApplication> pitchCampaign({
    required String campaignId,
    required CampaignPitch pitch,
  }) async {
    return const CampaignApplication(id: 'application-1', status: 'PENDING');
  }

  @override
  Future<CampaignPage> searchCampaigns({
    required CampaignMode mode,
    int page = 1,
    int limit = 20,
  }) async {
    return CampaignPage(
      campaigns: [_campaign],
      meta: const CampaignPageMeta(total: 1, page: 1, limit: 20, totalPages: 1),
    );
  }

  static final _campaign = CampaignRecord(
    id: 'campaign-1',
    title: 'GlowLab reel launch',
    slug: 'glowlab-reel-launch',
    description: 'Create a warm launch reel for a skincare drop.',
    status: 'OPEN',
    type: 'UGC',
    typeLabel: 'UGC',
    brand: 'GlowLab',
    brandUsername: 'glowlab',
    currency: 'INR',
    budgetLabel: 'INR 8.0k-12.0k',
    applicationWindow: 'Closes in 7 days',
    daysRemaining: 7,
    acceptedCount: 0,
    maxCreators: 2,
    applicationCount: 0,
    viewCount: 12,
    shareCount: 1,
    requiredNiches: const ['BEAUTY'],
    targetCountries: const ['India'],
    targetAgeGroups: const ['AGE_18_24'],
    targetGenders: const [],
    targetPlatforms: const ['INSTAGRAM'],
    requiredContentTypes: const ['REELS'],
    requiredLanguages: const ['English'],
    tierRequirement: 'ANY',
    matchScore: 88,
    hasApplied: false,
    isPublic: true,
    isFeatured: false,
    deliverables: const CampaignDeliverables(
      reels: 1,
      posts: 0,
      stories: 2,
      videos: 0,
    ),
    dos: const ['Show product texture.'],
    donts: const ['Avoid competing skincare brands.'],
    createdAt: DateTime(2026, 6, 1),
    updatedAt: DateTime(2026, 6, 1),
    applicationDeadline: DateTime(2026, 6, 9),
  );
}

class _FakeProfileRepository implements ProfileRepository {
  @override
  void close() {}

  @override
  Future<CreatorProfileDetails> fetchCurrentCreatorProfile() async {
    return const CreatorProfileDetails(
      coverImageUrl: '',
      headline: 'Creator hero from API',
      bio: 'Profile bio from API.',
      city: 'Mumbai',
      state: 'Maharashtra',
      country: 'India',
      availabilityStatus: 'OPEN',
      isOpenToWork: true,
      careerTier: 'RISING',
      languages: ['Hindi', 'English'],
      niches: ['BEAUTY', 'LIFESTYLE'],
      contentTypes: ['REEL', 'STORY'],
      totalReach: 12500,
      avgEngagementRate: 3.4,
      completedCampaigns: 7,
      avgRating: 4.8,
      reviewCount: 9,
    );
  }
}

class _FakeProfileActivityRepository implements ProfileActivityRepository {
  @override
  void close() {}

  @override
  Future<DiscoverFeedPage> fetchRecentActivity({
    required String username,
    int limit = 4,
  }) async {
    return const DiscoverFeedPage(
      posts: [
        DiscoverPost(
          id: 'activity-1',
          role: 'CREATOR',
          actorName: 'API Creator',
          actorHandle: '@api_creator',
          actorRoleLabel: 'Creator',
          timestampLabel: 'Just now',
          tone: DiscoverTone.cyan,
          formatLabel: 'Announcement',
          title: 'Fresh activity from API',
          body: 'A recent Discover post loaded for the profile activity card.',
          bodyJson: null,
          mediaKind: DiscoverMediaKind.photo,
          mediaTitle: 'Fresh activity from API',
          mediaMeta: '',
          mediaAspectRatio: '',
          engagement: DiscoverEngagement(
            likes: 12,
            comments: 3,
            reposts: 1,
            shares: 0,
            signals: 0,
          ),
          viewerLiked: false,
          viewerFollowing: true,
        ),
      ],
      nextCursor: null,
      hasMore: false,
    );
  }
}

class _FakeProfileToolkitRepository implements ProfileToolkitRepository {
  @override
  void close() {}

  @override
  Future<List<String>> fetchToolkitSkills() async {
    return const ['UGC', 'Storytelling', 'Video Editing'];
  }
}

class _FakeProfileServicesRepository implements ProfileServicesRepository {
  @override
  void close() {}

  @override
  Future<List<CreatorServicePackage>> fetchServicePackages() async {
    return const [
      CreatorServicePackage(
        id: 'service-1',
        name: 'Reel launch package',
        duration: '5',
        price: '500',
        features: ['Script, shoot, and edit'],
        iconKey: 'briefcase',
        sortOrder: 0,
      ),
    ];
  }

  @override
  Future<void> saveServicePackages({
    required List<CreatorServicePackage> previous,
    required List<CreatorServicePackage> next,
  }) async {}
}

class _FakeProfileProofRepository implements ProfileProofRepository {
  @override
  void close() {}

  @override
  Future<List<CreatorWorkHighlight>> fetchWorkHighlights() async {
    return const [
      CreatorWorkHighlight(
        id: 'proof-1',
        title: 'Launch proof case',
        client: 'GlowLab',
        platform: 'Instagram Reels',
        summary:
            '<p>A launch story with a sharp hook, creator-led tutorial, and simple product education.</p>',
        result: '1.2M views in two weeks',
        tags: ['Beauty', 'Launch'],
        coverUrl: '',
        sortOrder: 0,
      ),
    ];
  }

  @override
  Future<void> saveWorkHighlights({
    required List<CreatorWorkHighlight> previous,
    required List<CreatorWorkHighlight> next,
  }) async {}
}

class _FakeNotificationRepository implements NotificationRepository {
  int markAllReadCalls = 0;
  int markAllSeenCalls = 0;

  @override
  void close() {}

  @override
  Future<NotificationPageData> fetchNotifications() async {
    return NotificationPageData(
      items: [
        TierloomNotification(
          id: 'notification-1',
          type: 'SYSTEM_ALERT',
          title: 'Welcome to Tierloom Early Beta',
          body:
              "Welcome aboard, Rabin! You're officially onboarded in Tierloom's early beta.",
          actionUrl: null,
          isRead: false,
          readAt: null,
          createdAt: DateTime.now().subtract(const Duration(hours: 9)),
          requiredTier: 'FREE',
          locked: false,
        ),
      ],
    );
  }

  @override
  Future<int> fetchUnseenCount() async => 1;

  @override
  Future<void> markAllRead() async {
    markAllReadCalls += 1;
  }

  @override
  Future<void> markAllSeen() async {
    markAllSeenCalls += 1;
  }

  @override
  Future<void> markRead(String id) async {}
}
