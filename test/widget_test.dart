// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_quill_test/flutter_quill_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tierloom_android/features/auth/data/auth_models.dart';
import 'package:tierloom_android/features/auth/data/auth_session_store.dart';
import 'package:tierloom_android/features/campaigns/campaigns_screen.dart';
import 'package:tierloom_android/features/campaigns/data/campaign_api_service.dart';
import 'package:tierloom_android/features/campaigns/data/campaign_models.dart';
import 'package:tierloom_android/features/discover/data/discover_api_service.dart';
import 'package:tierloom_android/features/discover/data/discover_models.dart';
import 'package:tierloom_android/features/discover/discover_screen.dart';
import 'package:tierloom_android/features/discover/utils/discover_share_links.dart';
import 'package:tierloom_android/features/notifications/data/notification_api_service.dart';
import 'package:tierloom_android/features/notifications/data/notification_models.dart';
import 'package:tierloom_android/features/notifications/notifications_screen.dart';
import 'package:tierloom_android/features/profile/data/profile_api_service.dart';
import 'package:tierloom_android/features/profile/data/profile_models.dart';
import 'package:tierloom_android/features/profile/profile_screen.dart';
import 'package:tierloom_android/features/spotlight/screens/spotlight_screen.dart';
import 'package:tierloom_android/features/workspace/data/workspace_api_service.dart';
import 'package:tierloom_android/features/workspace/data/workspace_models.dart';
import 'package:tierloom_android/core/ui/app_text_scale_boundary.dart';
import 'package:tierloom_android/features/workspace/workspace_screen.dart';
import 'package:tierloom_android/main.dart';

const _creatorSession = AuthSession(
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
);

void main() {
  const secureStorageChannel = MethodChannel(
    'plugins.it_nomads.com/flutter_secure_storage',
  );

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, (call) async {
          switch (call.method) {
            case 'containsKey':
              return false;
            case 'read':
              return null;
            case 'readAll':
              return <String, String>{};
            case 'delete':
            case 'deleteAll':
            case 'write':
              return null;
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, null);
    authSessionStore.clear();
  });

  test('Discover share link uses mobile UTM and referrer', () {
    final uri = buildDiscoverPostShareUri(
      postId: 'post 1',
      referrer: const AuthUser(
        id: 'user-1',
        email: 'creator@example.com',
        username: 'api_creator',
        firstName: 'API',
        lastName: 'Creator',
        systemRole: SystemRole.creator,
        subscriptionTier: SubscriptionTier.free,
      ),
    );

    expect(uri.toString(), startsWith('https://www.tierloom.com/posts/'));
    expect(uri.pathSegments, ['posts', 'post 1']);
    expect(uri.queryParameters['utm_source'], 'share');
    expect(uri.queryParameters['utm_medium'], 'member_mobile_app');
    expect(uri.queryParameters['utm_campaign'], 'discover_post');
    expect(uri.queryParameters['rcm'], 'api_creator');
    expect(discoverPostIdFromShareUri(uri), 'post 1');
  });

  testWidgets('Tierloom app shows login screen', (WidgetTester tester) async {
    authSessionStore.clear();

    await tester.pumpWidget(const TierloomApp());

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.text('Sign in to your account'), findsOneWidget);
    expect(find.text('Sign in to Tierloom'), findsOneWidget);
  });

  testWidgets('Discover screen renders feed content', (
    WidgetTester tester,
  ) async {
    final repository = _FakeDiscoverRepository();

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          FlutterQuillLocalizations.delegate,
        ],
        supportedLocales: FlutterQuillLocalizations.supportedLocales,
        home: Scaffold(body: DiscoverScreen(feedRepository: repository)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Live creator launch'), findsOneWidget);
    expect(find.text('Ravina Kamboj'), findsOneWidget);
  });

  testWidgets('Discover screen excludes video posts from community feed', (
    WidgetTester tester,
  ) async {
    final repository = _FakeDiscoverRepository(
      posts: [
        _testDiscoverPost(id: 'text-1', title: 'Community update'),
        _testDiscoverPost(
          id: 'video-1',
          title: 'Creator spotlight video',
          mediaKind: DiscoverMediaKind.video,
          formatLabel: 'UGC Video',
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(home: DiscoverScreen(feedRepository: repository)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Community update'), findsOneWidget);
    expect(find.text('Creator spotlight video'), findsNothing);
  });

  testWidgets('Spotlight screen renders short video posts separately', (
    WidgetTester tester,
  ) async {
    final repository = _FakeDiscoverRepository(
      posts: [
        _testDiscoverPost(id: 'text-1', title: 'Community update'),
        _testDiscoverPost(
          id: 'video-1',
          title: 'Creator spotlight video',
          body: 'A vertical portfolio clip for brands.',
          mediaKind: DiscoverMediaKind.video,
          formatLabel: 'UGC Video',
          mediaMeta: 'UGC',
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(home: SpotlightScreen(feedRepository: repository)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Spotlight'), findsOneWidget);
    expect(find.text('Creator spotlight video'), findsNothing);
    expect(find.text('A vertical portfolio clip for brands.'), findsOneWidget);
    expect(find.text('Community update'), findsNothing);
    expect(find.text('Ravina Kamboj • Original audio'), findsOneWidget);
  });

  testWidgets('Tierloom shell system back returns to Discover tab first', (
    WidgetTester tester,
  ) async {
    authSessionStore.setSession(_creatorSession);

    await tester.pumpWidget(const MaterialApp(home: TierloomShell()));
    await tester.pump();

    await tester.tap(find.byIcon(Icons.play_circle_outline_rounded));
    await tester.pump();

    expect(find.byType(SpotlightScreen), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump();

    expect(find.byType(DiscoverScreen), findsOneWidget);
    expect(find.byType(SpotlightScreen), findsNothing);
  });

  testWidgets('Discover feed clamps device text scaling on narrow screens', (
    WidgetTester tester,
  ) async {
    final repository = _FakeDiscoverRepository(actorId: 'creator-2');
    await tester.binding.setSurfaceSize(const Size(360, 760));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 760),
            textScaler: TextScaler.linear(1.8),
          ),
          child: AppTextScaleBoundary(
            child: Scaffold(body: DiscoverScreen(feedRepository: repository)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      MediaQuery.textScalerOf(
        tester.element(find.byType(DiscoverScreen)),
      ).scale(16),
      16,
    );
    expect(find.text('Comment'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Comment'));
    await tester.pumpAndSettle();

    expect(find.text('Loved the hook here.'), findsOneWidget);
    expect(find.text('Reply'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Discover screen hides and restores chrome on feed scroll', (
    WidgetTester tester,
  ) async {
    final repository = _FakeDiscoverRepository(postCount: 8);
    final visibilityEvents = <bool>[];

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          FlutterQuillLocalizations.delegate,
        ],
        supportedLocales: FlutterQuillLocalizations.supportedLocales,
        home: Scaffold(
          body: DiscoverScreen(
            feedRepository: repository,
            onChromeVisibilityChanged: visibilityEvents.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -360));
    await tester.pump(const Duration(milliseconds: 240));

    expect(visibilityEvents, contains(false));

    await tester.drag(find.byType(ListView), const Offset(0, 80));
    await tester.pump(const Duration(milliseconds: 240));

    expect(visibilityEvents.last, isTrue);
  });

  testWidgets('Discover screen creates text posts', (
    WidgetTester tester,
  ) async {
    final repository = _FakeDiscoverRepository();
    final actionController = DiscoverActionController();

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          FlutterQuillLocalizations.delegate,
        ],
        supportedLocales: FlutterQuillLocalizations.supportedLocales,
        home: Scaffold(
          body: DiscoverScreen(
            feedRepository: repository,
            actionController: actionController,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final composerFuture = actionController.openPostComposer();
    await tester.pumpAndSettle();

    expect(find.text('New Post'), findsOneWidget);
    expect(find.text('Brand Collab'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Mobile post');
    await tester.quillEnterText(
      find.byKey(const ValueKey('discover-post-body-editor')),
      'Sharing a mobile Discover update #launch\n',
    );
    await tester.tap(find.text('Post to Discover'));
    await tester.pumpAndSettle();
    await composerFuture;

    expect(repository.createdPostDrafts, hasLength(1));
    expect(repository.createdPostDrafts.single.title, 'Mobile post');
    expect(repository.createdPostDrafts.single.tags, ['launch']);
    expect(find.text('Mobile post'), findsOneWidget);
    expect(find.text('Post published.'), findsOneWidget);
  });

  testWidgets('Discover screen follows post actors', (
    WidgetTester tester,
  ) async {
    final repository = _FakeDiscoverRepository(actorId: 'creator-2');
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
          home: Scaffold(body: DiscoverScreen(feedRepository: repository)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Follow'), findsOneWidget);

      await tester.tap(find.text('Follow'));
      await tester.pumpAndSettle();

      expect(repository.followCalls, ['creator-2']);
      expect(find.text('Follow'), findsNothing);
      expect(find.text('Following now'), findsOneWidget);
    } finally {
      authSessionStore.clear();
    }
  });

  testWidgets('Discover screen likes and reposts posts', (
    WidgetTester tester,
  ) async {
    final repository = _FakeDiscoverRepository(actorId: 'creator-2');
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
          home: Scaffold(body: DiscoverScreen(feedRepository: repository)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('3'), findsOneWidget);

      await tester.tap(find.text('Like'));
      await tester.pumpAndSettle();

      expect(repository.likeCalls, ['post-1']);
      expect(find.text('4'), findsOneWidget);

      await tester.tap(find.text('Repost'));
      await tester.pumpAndSettle();

      expect(repository.repostCalls, ['post-1']);
      expect(find.text('1 reposts'), findsOneWidget);
    } finally {
      authSessionStore.clear();
    }
  });

  testWidgets('Discover screen renders and creates comments', (
    WidgetTester tester,
  ) async {
    final repository = _FakeDiscoverRepository(actorId: 'creator-2');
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
        MaterialApp(home: DiscoverScreen(feedRepository: repository)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Comment'));
      await tester.pumpAndSettle();

      expect(repository.commentListCalls, ['post-1']);
      expect(find.text('Comments'), findsOneWidget);
      expect(find.text('Loved the hook here.'), findsOneWidget);
      expect(find.text('What was the brief?'), findsOneWidget);

      await tester.enterText(
        find.byType(TextField),
        'This is a fresh mobile comment.',
      );
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      expect(repository.createdComments, ['This is a fresh mobile comment.']);
      expect(find.text('This is a fresh mobile comment.'), findsOneWidget);
      expect(find.text('2 comments'), findsOneWidget);
    } finally {
      authSessionStore.clear();
    }
  });

  testWidgets('Discover repost rows keep their own comment counts', (
    WidgetTester tester,
  ) async {
    final repository = _FakeDiscoverRepository(
      commentsByPostId: const {
        'repost-1': DiscoverCommentsPage(
          items: [],
          nextCursor: null,
          hasMore: false,
          sort: DiscoverCommentSort.top,
        ),
      },
      posts: const [
        DiscoverPost(
          id: 'post-1',
          actorId: 'creator-2',
          role: 'CREATOR',
          actorName: 'Ravina Kamboj',
          actorHandle: '@ravina',
          actorRoleLabel: 'Creator',
          timestampLabel: 'Just now',
          tone: DiscoverTone.cyan,
          formatLabel: 'Post',
          title: 'Original post',
          body: 'The source post has comments.',
          bodyJson: null,
          mediaKind: DiscoverMediaKind.text,
          mediaTitle: 'Original post',
          mediaMeta: '',
          mediaAspectRatio: '',
          engagement: DiscoverEngagement(
            likes: 3,
            comments: 5,
            reposts: 1,
            shares: 0,
            signals: 0,
          ),
          viewerLiked: false,
          viewerFollowing: false,
          viewerReposted: false,
        ),
        DiscoverPost(
          id: 'repost-1',
          actorId: 'creator-3',
          originalPostId: 'post-1',
          role: 'CREATOR',
          actorName: 'API Creator',
          actorHandle: '@api_creator',
          actorRoleLabel: 'Creator',
          timestampLabel: 'Just now',
          tone: DiscoverTone.cyan,
          formatLabel: 'Repost',
          title: 'Repost',
          body: 'This repost has no comments yet.',
          bodyJson: null,
          mediaKind: DiscoverMediaKind.text,
          mediaTitle: 'Repost',
          mediaMeta: '',
          mediaAspectRatio: '',
          engagement: DiscoverEngagement(
            likes: 1,
            comments: 0,
            reposts: 1,
            shares: 0,
            signals: 0,
          ),
          viewerLiked: false,
          viewerFollowing: false,
          viewerReposted: false,
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(home: DiscoverScreen(feedRepository: repository)),
    );
    await tester.pumpAndSettle();

    expect(find.text('5 comments'), findsOneWidget);

    await tester.tap(find.text('Comment').first);
    await tester.pumpAndSettle();

    expect(repository.commentListCalls, ['post-1']);

    await tester.enterText(find.byType(TextField), 'Scoped to original.');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();

    expect(repository.createdCommentPostIds, ['post-1']);

    await tester.tap(find.byTooltip('Close comments'));
    await tester.pumpAndSettle();

    expect(find.text('6 comments'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -280));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Comment').last);
    await tester.pumpAndSettle();

    expect(repository.commentListCalls, ['post-1', 'repost-1']);
    expect(find.text('No comments yet'), findsOneWidget);
  });

  testWidgets('Discover post options delete owned posts', (
    WidgetTester tester,
  ) async {
    final repository = _FakeDiscoverRepository(actorId: 'user-1');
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
          home: Scaffold(body: DiscoverScreen(feedRepository: repository)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Post options'));
      await tester.pumpAndSettle();

      expect(find.text('Share post'), findsOneWidget);
      expect(find.text('Delete post'), findsOneWidget);

      await tester.tap(find.text('Delete post'));
      await tester.pumpAndSettle();

      expect(find.text('Delete post?'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(repository.deleteCalls, ['post-1']);
      expect(find.text('Live creator launch'), findsNothing);
    } finally {
      authSessionStore.clear();
    }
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
    expect(find.text('View details'), findsOneWidget);
    expect(find.text('Pitch'), findsNothing);
  });

  testWidgets('Workspace screen renders brand operations overview', (
    WidgetTester tester,
  ) async {
    final repository = _FakeWorkspaceRepository();
    authSessionStore.setSession(
      const AuthSession(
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
      ),
    );

    try {
      await tester.pumpWidget(
        MaterialApp(home: WorkspaceScreen(repository: repository)),
      );
      await tester.pumpAndSettle();

      expect(repository.overviewCalls, ['workspace-1']);
      expect(repository.activityCalls, ['workspace-1']);
      expect(repository.performanceCalls, ['workspace-1']);
      expect(find.text('GlowLab'), findsWidgets);
      expect(find.text('Brand campaign ops'), findsWidgets);
      expect(find.text('Campaign operations'), findsOneWidget);
      expect(find.text('Slots'), findsOneWidget);
      expect(find.text('Reserved budget'), findsNothing);
      expect(find.text('Recent activity'), findsOneWidget);
      expect(find.text('Review 4 pending applications'), findsOneWidget);
    } finally {
      authSessionStore.clear();
    }
  });

  testWidgets('Workspace applications screen filters creator applications', (
    WidgetTester tester,
  ) async {
    final repository = _FakeWorkspaceRepository();
    authSessionStore.setSession(
      const AuthSession(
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
      ),
    );

    try {
      await tester.pumpWidget(
        MaterialApp(home: WorkspaceScreen(repository: repository)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Open workspace menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Applications').last);
      await tester.pumpAndSettle();

      expect(find.text('Application queue'), findsOneWidget);
      expect(find.text('Anya Rao'), findsOneWidget);
      expect(find.text('Mira Shah'), findsOneWidget);

      await tester.enterText(find.byType(TextField).last, 'mira');
      await tester.pumpAndSettle();

      expect(find.text('Mira Shah'), findsOneWidget);
      expect(find.text('Anya Rao'), findsNothing);
    } finally {
      authSessionStore.clear();
    }
  });

  testWidgets('Workspace wallet screen renders payout feed', (
    WidgetTester tester,
  ) async {
    final repository = _FakeWorkspaceRepository();
    authSessionStore.setSession(
      const AuthSession(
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
      ),
    );

    try {
      await tester.pumpWidget(
        MaterialApp(home: WorkspaceScreen(repository: repository)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Open workspace menu'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Wallet & payouts'),
        160,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Wallet & payouts').last);
      await tester.pumpAndSettle();

      expect(find.text('Escrow & payouts'), findsOneWidget);
      expect(find.text('Payout feed'), findsOneWidget);
      expect(find.text('test reel send'), findsOneWidget);
      expect(find.text('Sourav Dutta  @sourav'), findsOneWidget);

      await tester.enterText(find.byType(TextField).last, 'missing');
      await tester.pumpAndSettle();

      expect(
        find.text('No payouts match the current filters.'),
        findsOneWidget,
      );
    } finally {
      authSessionStore.clear();
    }
  });

  testWidgets('Workspace settings screen renders settings sections', (
    WidgetTester tester,
  ) async {
    final repository = _FakeWorkspaceRepository();
    authSessionStore.setSession(
      const AuthSession(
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
      ),
    );

    try {
      await tester.pumpWidget(
        MaterialApp(home: WorkspaceScreen(repository: repository)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Open workspace menu'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Settings'),
        180,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Settings').last);
      await tester.pumpAndSettle();

      expect(find.text('Workspace settings'), findsOneWidget);
      expect(find.text('Workspace identity'), findsOneWidget);
      expect(find.text('Notification preferences'), findsOneWidget);
      expect(find.text('New creator applications'), findsOneWidget);
      expect(find.text('Campaign defaults'), findsOneWidget);
    } finally {
      authSessionStore.clear();
    }
  });

  testWidgets('Workspace screen explains creator access', (
    WidgetTester tester,
  ) async {
    authSessionStore.setSession(
      const AuthSession(
        accessToken: 'access-token',
        refreshToken: 'refresh-token',
        user: AuthUser(
          id: 'creator-1',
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
      await tester.pumpWidget(const MaterialApp(home: WorkspaceScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Workspace is for brand operators'), findsOneWidget);
      expect(find.textContaining('Creators browse campaigns'), findsOneWidget);
    } finally {
      authSessionStore.clear();
    }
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

  testWidgets('Profile screen renders public profile without owner controls', (
    WidgetTester tester,
  ) async {
    final repository = _FakeProfileRepository();
    final activityRepository = _FakeProfileActivityRepository();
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
            profileId: 'user-2',
            username: 'public_creator',
            profileType: 'CREATOR',
            repository: repository,
            activityRepository: activityRepository,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(repository.publicFetchCalls, 1);
      expect(repository.currentFetchCalls, 0);
      expect(find.text('Public creator hero'), findsOneWidget);
      expect(
        find.text('Recent Discover posts from Public Creator.'),
        findsOneWidget,
      );
      expect(find.text('Edit Cover'), findsNothing);
      expect(find.text('Post update'), findsNothing);
      expect(find.text('Add'), findsNothing);
      expect(find.text('Add proof'), findsNothing);
      expect(find.byTooltip('Edit service'), findsNothing);
      expect(find.byTooltip('Edit proof'), findsNothing);
      expect(find.byTooltip('Delete proof'), findsNothing);
    } finally {
      authSessionStore.clear();
    }
  });

  testWidgets('Profile screen renders brand profile with brand layout', (
    WidgetTester tester,
  ) async {
    final repository = _FakeBrandProfileRepository();
    final activityRepository = _FakeProfileActivityRepository();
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
            profileId: 'brand-1',
            username: 'lunera_beauty',
            profileType: 'BRAND',
            repository: repository,
            activityRepository: activityRepository,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(repository.publicFetchCalls, 1);
      expect(find.text('Lunera Beauty'), findsWidgets);
      expect(
        find.text('Science-backed skincare for modern self-care.'),
        findsOneWidget,
      );
      expect(find.text('About'), findsOneWidget);
      expect(find.text('Match signals'), findsOneWidget);
      expect(find.text('Social'), findsOneWidget);
      expect(find.text('Campaigns'), findsWidgets);
      expect(find.text('Edit Cover'), findsNothing);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
      expect(find.text('Toolkit'), findsNothing);
      expect(find.text('Quick Fit'), findsNothing);
      expect(find.text('Start a post...'), findsNothing);
    } finally {
      authSessionStore.clear();
    }
  });

  testWidgets(
    'Profile screen enables owner controls for current brand profile',
    (WidgetTester tester) async {
      final repository = _FakeBrandProfileRepository();
      final activityRepository = _FakeProfileActivityRepository();
      authSessionStore.setSession(
        const AuthSession(
          accessToken: 'access-token',
          refreshToken: 'refresh-token',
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
        ),
      );

      try {
        await tester.pumpWidget(
          MaterialApp(
            home: ProfileScreen(
              repository: repository,
              activityRepository: activityRepository,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(repository.currentFetchCalls, 1);
        expect(repository.publicFetchCalls, 0);
        expect(find.text('Lunera Beauty'), findsWidgets);
        expect(find.text('Edit Cover'), findsOneWidget);
        expect(find.byIcon(Icons.edit_outlined), findsWidgets);

        await tester.tap(find.text('Edit Cover'));
        await tester.pumpAndSettle();

        expect(find.text('Brand editor'), findsOneWidget);
        expect(
          find.text(
            'Brand profile editing is not available in the mobile app yet.',
          ),
          findsOneWidget,
        );
      } finally {
        authSessionStore.clear();
      }
    },
  );

  testWidgets('Profile screen hides owner controls for another brand profile', (
    WidgetTester tester,
  ) async {
    final repository = _FakeBrandProfileRepository();
    final activityRepository = _FakeProfileActivityRepository();
    authSessionStore.setSession(
      const AuthSession(
        accessToken: 'access-token',
        refreshToken: 'refresh-token',
        user: AuthUser(
          id: 'brand-user-2',
          email: 'brand@example.com',
          username: 'glowlab',
          firstName: 'Glow',
          lastName: 'Lab',
          systemRole: SystemRole.brand,
          subscriptionTier: SubscriptionTier.free,
          brandProfile: BrandProfileClaim(
            id: 'brand-2',
            workspaceId: 'workspace-2',
            companyName: 'GlowLab',
          ),
        ),
      ),
    );

    try {
      await tester.pumpWidget(
        MaterialApp(
          home: ProfileScreen(
            profileId: 'brand-1',
            username: 'lunera_beauty',
            profileType: 'BRAND',
            repository: repository,
            activityRepository: activityRepository,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(repository.currentFetchCalls, 0);
      expect(repository.publicFetchCalls, 1);
      expect(find.text('Lunera Beauty'), findsWidgets);
      expect(find.text('Edit Cover'), findsNothing);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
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

DiscoverPost _testDiscoverPost({
  required String id,
  required String title,
  String body = 'A fresh Discover post from the API.',
  DiscoverMediaKind mediaKind = DiscoverMediaKind.text,
  String formatLabel = 'Post',
  String mediaMeta = '',
}) {
  return DiscoverPost(
    id: id,
    actorId: 'creator-2',
    role: 'CREATOR',
    actorName: 'Ravina Kamboj',
    actorHandle: '@ravina',
    actorRoleLabel: 'Creator',
    timestampLabel: 'Just now',
    tone: DiscoverTone.cyan,
    formatLabel: formatLabel,
    title: title,
    body: body,
    bodyJson: null,
    mediaKind: mediaKind,
    mediaTitle: title,
    mediaMeta: mediaMeta,
    mediaAspectRatio: mediaKind == DiscoverMediaKind.video ? '9/16' : '',
    engagement: const DiscoverEngagement(
      likes: 3,
      comments: 1,
      reposts: 0,
      shares: 0,
      signals: 0,
    ),
    viewerLiked: false,
    viewerFollowing: false,
    viewerReposted: false,
  );
}

class _FakeDiscoverRepository implements DiscoverFeedRepository {
  _FakeDiscoverRepository({
    this.actorId,
    this.postCount = 1,
    this.posts,
    this.commentsByPostId = const {},
  });

  final String? actorId;
  final int postCount;
  final List<DiscoverPost>? posts;
  final Map<String, DiscoverCommentsPage> commentsByPostId;
  final List<String> followCalls = [];
  final List<String> unfollowCalls = [];
  final List<String> likeCalls = [];
  final List<String> repostCalls = [];
  final List<String> deleteCalls = [];
  final List<String> commentListCalls = [];
  final List<String> createdCommentPostIds = [];
  final List<String> createdComments = [];
  final List<String> commentLikeCalls = [];
  final List<DiscoverCreatePostDraft> createdPostDrafts = [];

  @override
  void close() {}

  @override
  Future<DiscoverFeedPage> fetchFeed({String? cursor, int limit = 20}) async {
    final posts = this.posts;
    if (posts != null) {
      return DiscoverFeedPage(posts: posts, nextCursor: null, hasMore: false);
    }

    return DiscoverFeedPage(
      posts: List.generate(postCount, (index) {
        final suffix = index == 0 ? '' : ' ${index + 1}';
        return DiscoverPost(
          id: 'post-${index + 1}',
          actorId: actorId,
          role: 'CREATOR',
          actorName: 'Ravina Kamboj',
          actorHandle: '@ravina',
          actorRoleLabel: 'Creator',
          timestampLabel: 'Just now',
          tone: DiscoverTone.cyan,
          formatLabel: 'Post',
          title: 'Live creator launch$suffix',
          body: 'A fresh Discover post from the API.',
          bodyJson: null,
          mediaKind: DiscoverMediaKind.text,
          mediaTitle: 'Live creator launch$suffix',
          mediaMeta: '',
          mediaAspectRatio: '',
          engagement: const DiscoverEngagement(
            likes: 3,
            comments: 1,
            reposts: 0,
            shares: 0,
            signals: 0,
          ),
          viewerLiked: false,
          viewerFollowing: false,
          viewerReposted: false,
        );
      }),
      nextCursor: null,
      hasMore: false,
    );
  }

  @override
  Future<DiscoverPost> fetchPost(String postId) async =>
      (await fetchFeed()).posts.first;

  @override
  Future<DiscoverPost> createPost(DiscoverCreatePostDraft draft) async {
    createdPostDrafts.add(draft);
    return DiscoverPost(
      id: 'created-post-${createdPostDrafts.length}',
      actorId: 'user-1',
      role: 'CREATOR',
      actorName: 'API Creator',
      actorHandle: '@api_creator',
      actorRoleLabel: 'Creator',
      timestampLabel: 'Just now',
      tone: DiscoverTone.cyan,
      formatLabel: draft.formatLabel,
      title: draft.title,
      body: draft.body,
      bodyJson: draft.bodyJson,
      mediaKind: DiscoverMediaKind.announcement,
      mediaTitle: draft.mediaTitle,
      mediaMeta: draft.mediaMeta ?? '',
      mediaAspectRatio: draft.mediaAspectRatio ?? '',
      engagement: const DiscoverEngagement(
        likes: 0,
        comments: 0,
        reposts: 0,
        shares: 0,
        signals: 0,
      ),
      viewerLiked: false,
      viewerFollowing: false,
      viewerReposted: false,
    );
  }

  @override
  Future<DiscoverFollowState> followUser(String targetUserId) async {
    followCalls.add(targetUserId);
    return const DiscoverFollowState(isFollowing: true);
  }

  @override
  Future<DiscoverFollowState> unfollowUser(String targetUserId) async {
    unfollowCalls.add(targetUserId);
    return const DiscoverFollowState(isFollowing: false);
  }

  @override
  Future<DiscoverToggleEngagementState> togglePostLike(String postId) async {
    likeCalls.add(postId);
    return const DiscoverToggleEngagementState(active: true, count: 4);
  }

  @override
  Future<DiscoverPost> repostPost(String postId) async {
    repostCalls.add(postId);
    return DiscoverPost(
      id: 'repost-1',
      actorId: 'user-1',
      originalPostId: postId,
      role: 'CREATOR',
      actorName: 'API Creator',
      actorHandle: '@api_creator',
      actorRoleLabel: 'Creator',
      timestampLabel: 'Just now',
      tone: DiscoverTone.cyan,
      formatLabel: 'Repost',
      title: 'Repost',
      body: '',
      bodyJson: null,
      mediaKind: DiscoverMediaKind.announcement,
      mediaTitle: '',
      mediaMeta: '',
      mediaAspectRatio: '',
      engagement: const DiscoverEngagement(
        likes: 0,
        comments: 0,
        reposts: 0,
        shares: 0,
        signals: 0,
      ),
      viewerLiked: false,
      viewerFollowing: false,
      viewerReposted: true,
    );
  }

  @override
  Future<DiscoverShareState> sharePost(String postId) async {
    return DiscoverShareState(id: postId, shareCount: 1, alreadyShared: false);
  }

  @override
  Future<void> deletePost(String postId) async {
    deleteCalls.add(postId);
  }

  @override
  Future<DiscoverCommentsPage> fetchComments({
    required String postId,
    String? cursor,
    int limit = 20,
    DiscoverCommentSort sort = DiscoverCommentSort.top,
    int replyPreview = 2,
  }) async {
    commentListCalls.add(postId);
    final page = commentsByPostId[postId];
    if (page != null) return page;

    return const DiscoverCommentsPage(
      items: [
        DiscoverComment(
          id: 'comment-1',
          postId: 'post-1',
          rootId: 'comment-1',
          depth: 0,
          authorId: 'creator-2',
          authorName: 'Ravina Kamboj',
          authorHandle: '@ravina',
          authorRoleLabel: 'Creator',
          body: 'Loved the hook here.',
          isEdited: false,
          isDeleted: false,
          likeCount: 2,
          replyCount: 1,
          viewerHasLiked: false,
          createdAtLabel: 'Just now',
          replies: [
            DiscoverComment(
              id: 'reply-1',
              postId: 'post-1',
              parentId: 'comment-1',
              rootId: 'comment-1',
              depth: 1,
              authorId: 'user-1',
              authorName: 'API Creator',
              authorHandle: '@api_creator',
              authorRoleLabel: 'Creator',
              body: 'What was the brief?',
              isEdited: false,
              isDeleted: false,
              likeCount: 0,
              replyCount: 0,
              viewerHasLiked: false,
              createdAtLabel: 'Just now',
              replies: [],
            ),
          ],
        ),
      ],
      nextCursor: null,
      hasMore: false,
      sort: DiscoverCommentSort.top,
    );
  }

  @override
  Future<DiscoverCommentRepliesPage> fetchCommentReplies({
    required String parentId,
    String? cursor,
    int limit = 10,
  }) async {
    return const DiscoverCommentRepliesPage(
      items: [],
      nextCursor: null,
      hasMore: false,
    );
  }

  @override
  Future<DiscoverComment> createComment({
    required String postId,
    required String body,
    String? parentId,
  }) async {
    createdCommentPostIds.add(postId);
    createdComments.add(body);
    return DiscoverComment(
      id: 'comment-created-${createdComments.length}',
      postId: postId,
      parentId: parentId,
      rootId: parentId ?? 'comment-created-${createdComments.length}',
      depth: parentId == null ? 0 : 1,
      authorId: 'user-1',
      authorName: 'API Creator',
      authorHandle: '@api_creator',
      authorRoleLabel: 'Creator',
      body: body,
      isEdited: false,
      isDeleted: false,
      likeCount: 0,
      replyCount: 0,
      viewerHasLiked: false,
      createdAtLabel: 'Just now',
      replies: const [],
    );
  }

  @override
  Future<DiscoverCommentLikeState> toggleCommentLike(String commentId) async {
    commentLikeCalls.add(commentId);
    return DiscoverCommentLikeState(id: commentId, liked: true, likeCount: 3);
  }
}

class _FakeWorkspaceRepository implements WorkspaceRepository {
  final List<String> overviewCalls = [];
  final List<String> activityCalls = [];
  final List<String> performanceCalls = [];

  @override
  void close() {}

  @override
  Future<WorkspaceOverview> fetchOverview(String workspaceId) async {
    overviewCalls.add(workspaceId);
    return const WorkspaceOverview(
      campaigns: WorkspaceCampaignStats(
        live: 3,
        draft: 2,
        paused: 0,
        closed: 1,
        totalCreatorSlots: 12,
        reservedBudgetMin: 120000,
        reservedBudgetMax: 180000,
        currency: 'INR',
      ),
      applications: WorkspaceApplicationStats(
        pending: 4,
        accepted: 8,
        rejected: 2,
        total: 14,
      ),
      health: WorkspaceHealthScore(
        overallScore: 82,
        briefQuality: 88,
        budgetClarity: 76,
        approvalSpeed: 81,
        briefQualityReason: 'All briefs are well-structured',
        budgetClarityReason: 'All live campaigns have budgets defined',
        approvalSpeedReason: 'Avg. 2d review time',
      ),
    );
  }

  @override
  Future<WorkspaceActivity> fetchActivity(String workspaceId) async {
    activityCalls.add(workspaceId);
    return WorkspaceActivity(
      items: [
        WorkspaceActivityEntry(
          id: 'activity-1',
          event: 'CREATOR_APPLIED',
          label: 'Anya Rao applied to GlowLab reel launch',
          createdAt: DateTime.now().subtract(const Duration(hours: 2)),
        ),
      ],
    );
  }

  @override
  Future<CampaignPerformance> fetchCampaignPerformance(
    String workspaceId, {
    int days = 30,
  }) async {
    performanceCalls.add(workspaceId);
    return CampaignPerformance(
      days: days,
      dailyApplications: [
        DailyApplicationPoint(
          date: DateTime.now().subtract(const Duration(days: 2)),
          count: 1,
        ),
        DailyApplicationPoint(
          date: DateTime.now().subtract(const Duration(days: 1)),
          count: 3,
        ),
      ],
      perCampaign: const [
        CampaignPerformanceSummary(
          campaignId: 'campaign-1',
          title: 'GlowLab reel launch',
          status: 'OPEN',
          applicationsInPeriod: 4,
          totalApplications: 9,
          pendingApplications: 4,
          acceptedApplications: 5,
        ),
      ],
      summary: const CampaignPerformanceTotals(
        totalApplications: 4,
        avgPerDay: 2,
        peakDay: null,
        peakCount: 3,
      ),
    );
  }

  @override
  Future<List<CampaignRecord>> fetchWorkspaceCampaigns(
    String workspaceId,
  ) async {
    return [_FakeCampaignRepository._campaign];
  }

  @override
  Future<CampaignRecord> fetchWorkspaceCampaign(String campaignId) async {
    return _FakeCampaignRepository._campaign;
  }

  @override
  Future<CampaignRecord> createWorkspaceCampaign(
    WorkspaceCampaignDraft draft,
  ) async {
    return _FakeCampaignRepository._campaign;
  }

  @override
  Future<CampaignRecord> publishWorkspaceCampaign(String campaignId) async {
    return _FakeCampaignRepository._campaign.copyWith();
  }

  @override
  Future<List<WorkspaceCampaignApplication>> fetchCampaignApplications(
    String campaignId,
  ) async {
    return [
      WorkspaceCampaignApplication(
        id: 'application-1',
        status: 'PENDING',
        creatorName: 'Anya Rao',
        creatorHandle: '@anya',
        createdAt: DateTime(2026, 6, 2),
        primaryPlatform: 'INSTAGRAM',
        pitchMessage: 'I can create a warm skincare reel.',
        followersCount: 12500,
        engagementRate: 4.2,
        avgRating: 4.8,
        city: 'Mumbai',
        country: 'India',
        careerTier: 'RISING',
        niches: ['BEAUTY', 'SKINCARE'],
      ),
      WorkspaceCampaignApplication(
        id: 'application-2',
        status: 'ACCEPTED',
        creatorName: 'Mira Shah',
        creatorHandle: '@mira',
        createdAt: DateTime(2026, 6, 1),
        primaryPlatform: 'YOUTUBE',
        followersCount: 8800,
        engagementRate: 3.1,
        city: 'Pune',
        country: 'India',
        careerTier: 'NEWCOMER',
        niches: ['BEAUTY'],
      ),
    ];
  }

  @override
  Future<WorkspacePayouts> fetchWorkspacePayouts({
    String status = 'ALL',
    String? query,
    String? cursor,
    int limit = 50,
  }) async {
    return WorkspacePayouts(
      summary: const WorkspacePayoutsSummary(
        totalEscrowAmount: 1,
        scheduledCount: 0,
        heldCount: 0,
        reviewCount: 0,
        paidCount: 1,
      ),
      payouts: [
        WorkspacePayoutRecord(
          id: 'payout-1',
          offerId: 'offer-1',
          title: 'test reel send',
          creatorName: 'Sourav Dutta',
          creatorHandle: '@sourav',
          status: 'PAID',
          direction: 'OUTBOUND',
          dealValue: 22,
          brandTotalCost: 22,
          netPayout: 21,
          currency: 'INR',
          dueDate: DateTime(2026, 6, 4),
          lastUpdatedAt: DateTime.now().subtract(const Duration(hours: 2)),
          nextAction: 'Payout settled',
          isDisputed: false,
          offerUrl: '/offers/offer-1',
        ),
      ],
      nextCursor: null,
      hasMore: false,
    );
  }

  @override
  Future<WorkspaceSettings> fetchWorkspaceSettings(String workspaceId) async {
    return const WorkspaceSettings(
      workspaceId: 'workspace-1',
      notificationPreferences: WorkspaceNotificationPreferences.defaults(),
      updatedAt: null,
    );
  }

  @override
  Future<WorkspaceSettings> updateWorkspaceSettings({
    required String workspaceId,
    required WorkspaceNotificationPreferences notificationPreferences,
  }) async {
    return WorkspaceSettings(
      workspaceId: workspaceId,
      notificationPreferences: notificationPreferences,
      updatedAt: DateTime.now(),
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
  int currentFetchCalls = 0;
  int publicFetchCalls = 0;

  @override
  void close() {}

  @override
  Future<CreatorProfileDetails> fetchCurrentCreatorProfile() async {
    currentFetchCalls += 1;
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

  @override
  Future<CreatorProfileDetails> fetchPublicProfile({
    String? username,
    String? profileId,
    String? profileType,
  }) async {
    publicFetchCalls += 1;
    return const CreatorProfileDetails(
      userId: 'user-2',
      username: 'public_creator',
      displayName: 'Public Creator',
      coverImageUrl: '',
      headline: 'Public creator hero',
      bio: 'Read-only public profile.',
      city: 'Delhi',
      country: 'India',
      availabilityStatus: 'OPEN',
      isOpenToWork: true,
      careerTier: 'MICRO',
      languages: ['English'],
      niches: ['LIFESTYLE'],
      contentTypes: ['REEL'],
      skills: ['Public UGC'],
      servicePackages: [
        CreatorServicePackage(
          id: 'public-service-1',
          name: 'Public reel package',
          duration: '7',
          price: '750',
          features: ['Concept and delivery'],
          iconKey: 'briefcase',
          sortOrder: 0,
        ),
      ],
      workHighlights: [
        CreatorWorkHighlight(
          id: 'public-proof-1',
          title: 'Public proof case',
          client: 'BrightCo',
          platform: 'Instagram',
          summary: 'A public proof case.',
          result: '300K impressions',
          tags: ['Public'],
          coverUrl: '',
          sortOrder: 0,
        ),
      ],
    );
  }
}

class _FakeBrandProfileRepository implements ProfileRepository {
  int currentFetchCalls = 0;
  int publicFetchCalls = 0;

  @override
  void close() {}

  @override
  Future<CreatorProfileDetails> fetchCurrentCreatorProfile() async {
    currentFetchCalls += 1;
    return _brandProfile;
  }

  @override
  Future<CreatorProfileDetails> fetchPublicProfile({
    String? username,
    String? profileId,
    String? profileType,
  }) async {
    publicFetchCalls += 1;
    return _brandProfile;
  }

  static const _brandProfile = CreatorProfileDetails(
    profileId: 'brand-1',
    userId: 'brand-user-1',
    username: 'lunera_beauty',
    displayName: 'Lunera Beauty',
    profileType: 'BRAND',
    headline: 'Science-backed skincare for modern self-care.',
    bio:
        'Lunera Beauty creates premium skincare and beauty products designed for creators and everyday routines.',
    city: 'Hyderabad',
    country: 'India',
    websiteUrl: 'https://www.lunerabeauty.com',
    employeeCountLabel: '11-50 employees',
    foundedYear: '2010',
    availabilityStatus: 'OPEN',
    isOpenToWork: true,
    careerTier: 'MID',
    languages: [],
    niches: ['BEAUTY', 'LIFESTYLE'],
    contentTypes: ['ANNOUNCEMENT'],
    totalFollowers: 1,
    completedCampaigns: 0,
  );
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
          viewerReposted: false,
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
