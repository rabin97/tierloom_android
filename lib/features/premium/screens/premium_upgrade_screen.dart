import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/analytics/app_analytics.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import '../../settings/data/settings_api_service.dart';
import '../../settings/data/settings_models.dart';
import '../controllers/premium_checkout_controller.dart';

class PremiumUpgradeScreen extends StatefulWidget {
  const PremiumUpgradeScreen({
    super.key,
    required this.onBack,
    SettingsRepository? repository,
  }) : _repository = repository;

  final VoidCallback onBack;
  final SettingsRepository? _repository;

  @override
  State<PremiumUpgradeScreen> createState() => _PremiumUpgradeScreenState();
}

class _PremiumUpgradeScreenState extends State<PremiumUpgradeScreen> {
  late final SettingsRepository _repository;
  late final bool _ownsRepository;
  late final PremiumCheckoutController _checkout;
  late Future<List<SettingsPlan>> _plansFuture;

  SettingsSubscription? _subscription;
  PremiumCheckoutPhase _lastObservedPhase = PremiumCheckoutPhase.idle;

  @override
  void initState() {
    super.initState();
    _repository = widget._repository ?? SettingsApiService();
    _ownsRepository = widget._repository == null;
    _plansFuture = _repository.fetchPlans();
    _checkout = PremiumCheckoutController();
    _checkout.addListener(_handleCheckoutChanged);
    appAnalytics.track(PremiumEvents.pageViewed);
    _loadSubscription();
  }

  @override
  void dispose() {
    _checkout.removeListener(_handleCheckoutChanged);
    _checkout.dispose();
    if (_ownsRepository) _repository.close();
    super.dispose();
  }

  Future<void> _loadSubscription() async {
    try {
      final subscription = await _repository.fetchSubscription();
      if (!mounted) return;
      setState(() => _subscription = subscription);
    } catch (error) {
      // Non-blocking: the page still works without the current status.
      appAnalytics.error('Failed to load subscription status', cause: error);
    }
  }

  void _handleCheckoutChanged() {
    if (!mounted) return;
    final phase = _checkout.phase;
    final phaseChanged = phase != _lastObservedPhase;
    _lastObservedPhase = phase;
    setState(() {});
    if (!phaseChanged) return;

    if (phase == PremiumCheckoutPhase.success) {
      _loadSubscription();
      _showSuccessDialog();
    } else if (phase == PremiumCheckoutPhase.failed) {
      if (_checkout.canRetryVerification) {
        _showVerificationFailedDialog();
      } else {
        _showErrorSnackBar();
      }
    }
  }

  Future<void> _onUpgradePressed(SettingsPlan plan) async {
    if (_checkout.isBusy) return; // Block duplicate payment requests.
    appAnalytics.track(PremiumEvents.upgradeClicked, {'tier': plan.tier});

    final confirmed = await _PaymentSummarySheet.show(context, plan: plan);
    if (!mounted || confirmed != true) return;
    await _checkout.startCheckout(plan);
  }

  void _showErrorSnackBar() {
    final message = _checkout.errorMessage;
    if (message == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  void _showSuccessDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _PremiumColors.panel,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        icon: const Icon(
          Icons.workspace_premium_rounded,
          color: _PremiumColors.accent,
          size: 44,
        ),
        title: Text(
          'Premium is active!',
          textAlign: TextAlign.center,
          style: _PremiumText.sectionTitle,
        ),
        content: Text(
          'Your payment was verified and your Premium membership is now '
          'active. All Premium features are unlocked.',
          textAlign: TextAlign.center,
          style: _PremiumText.body,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            style: FilledButton.styleFrom(
              backgroundColor: _PremiumColors.button,
              foregroundColor: Colors.white,
            ),
            child: const Text('Start exploring'),
          ),
        ],
      ),
    );
  }

  void _showVerificationFailedDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _PremiumColors.panel,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        icon: const Icon(
          Icons.error_outline_rounded,
          color: Colors.orangeAccent,
          size: 44,
        ),
        title: Text(
          'Verification pending',
          textAlign: TextAlign.center,
          style: _PremiumText.sectionTitle,
        ),
        content: Text(
          _checkout.errorMessage ??
              'Your payment was received but could not be verified yet.',
          textAlign: TextAlign.center,
          style: _PremiumText.body,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Later'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _checkout.retryVerification();
            },
            style: FilledButton.styleFrom(
              backgroundColor: _PremiumColors.button,
              foregroundColor: Colors.white,
            ),
            child: const Text('Retry verification'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = authSessionStore.user;
    final firstName = user?.firstName.trim().isNotEmpty == true
        ? user!.firstName.trim()
        : 'Creator';
    final role = user?.systemRole ?? SystemRole.creator;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: _PremiumColors.background,
        systemNavigationBarColor: _PremiumColors.background,
      ),
      child: Scaffold(
        backgroundColor: _PremiumColors.background,
        body: SafeArea(
          bottom: false,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _PremiumTopBar(onBack: widget.onBack)),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 32, 16, 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Column(
                        children: [
                          Text(
                            '$firstName, unlock your full potential with Premium',
                            textAlign: TextAlign.center,
                            style: _PremiumText.hero(context),
                          ),
                          const SizedBox(height: 22),
                          const _SocialProof(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: FutureBuilder<List<SettingsPlan>>(
                  future: _plansFuture,
                  builder: (context, snapshot) {
                    return _PremiumPlanSection(
                      priceState: _PremiumPriceState.fromSnapshot(
                        snapshot,
                        role: role,
                      ),
                      subscription: _subscription,
                      checkoutPhase: _checkout.phase,
                      onUpgrade: _onUpgradePressed,
                    );
                  },
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 34)),
              const SliverToBoxAdapter(child: _PremiumFaqSection()),
              const SliverToBoxAdapter(child: SizedBox(height: 40)),
            ],
          ),
        ),
      ),
    );
  }
}

class _PremiumTopBar extends StatelessWidget {
  const _PremiumTopBar({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
      decoration: const BoxDecoration(
        color: _PremiumColors.background,
        border: Border(bottom: BorderSide(color: _PremiumColors.hairline)),
      ),
      child: Row(
        children: [
          Image.asset(
            'assets/brand/tierloom-mark.png',
            width: 34,
            height: 34,
            errorBuilder: (_, _, _) => const Icon(
              Icons.workspace_premium_rounded,
              color: AppColors.primary,
              size: 30,
            ),
          ),
          const SizedBox(width: 10),
          Text('Tierloom', style: _PremiumText.logo),
          const Spacer(),
          TextButton.icon(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded, size: 18),
            label: const Text('Go back'),
            style: TextButton.styleFrom(
              foregroundColor: _PremiumColors.text,
              textStyle: _PremiumText.navLink,
            ),
          ),
        ],
      ),
    );
  }
}

class _SocialProof extends StatelessWidget {
  const _SocialProof();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 10,
      children: const [
        _AvatarStack(),
        Text(
          'Join thousands of top performers using Premium',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _PremiumColors.muted,
            fontSize: 14,
            fontWeight: FontWeight.w500,
            height: 1.35,
            letterSpacing: 0,
            fontFamily: _PremiumFonts.sans,
            fontFamilyFallback: _PremiumFonts.sansFallback,
          ),
        ),
      ],
    );
  }
}

class _AvatarStack extends StatelessWidget {
  const _AvatarStack();

  @override
  Widget build(BuildContext context) {
    const avatars = [
      _AvatarSpec(Color(0xFF6D8CFF), 'A'),
      _AvatarSpec(Color(0xFF23334D), 'R'),
      _AvatarSpec(Color(0xFFB91C54), 'M'),
    ];

    return SizedBox(
      width: 76,
      height: 34,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var index = 0; index < avatars.length; index++)
            Positioned(
              left: index * 22,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _PremiumColors.background,
                    width: 2,
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      avatars[index].color.withValues(alpha: 0.94),
                      Color.lerp(avatars[index].color, Colors.black, 0.38)!,
                    ],
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  avatars[index].label,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0,
                    fontFamily: _PremiumFonts.sans,
                    fontFamilyFallback: _PremiumFonts.sansFallback,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PremiumPlanSection extends StatelessWidget {
  const _PremiumPlanSection({
    required this.priceState,
    required this.subscription,
    required this.checkoutPhase,
    required this.onUpgrade,
  });

  final _PremiumPriceState priceState;
  final SettingsSubscription? subscription;
  final PremiumCheckoutPhase checkoutPhase;
  final ValueChanged<SettingsPlan> onUpgrade;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 720;

              return DecoratedBox(
                decoration: BoxDecoration(
                  color: _PremiumColors.panel,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: _PremiumColors.border),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: isWide
                      ? IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                flex: 5,
                                child: _PremiumPricePane(
                                  priceState: priceState,
                                  subscription: subscription,
                                  checkoutPhase: checkoutPhase,
                                  onUpgrade: onUpgrade,
                                ),
                              ),
                              const VerticalDivider(
                                width: 1,
                                thickness: 1,
                                color: _PremiumColors.border,
                              ),
                              const Expanded(
                                flex: 8,
                                child: _PremiumBenefitsPane(),
                              ),
                            ],
                          ),
                        )
                      : Column(
                          children: [
                            _PremiumPricePane(
                              priceState: priceState,
                              subscription: subscription,
                              checkoutPhase: checkoutPhase,
                              onUpgrade: onUpgrade,
                            ),
                            const Divider(
                              height: 1,
                              thickness: 1,
                              color: _PremiumColors.border,
                            ),
                            const _PremiumBenefitsPane(),
                          ],
                        ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PremiumPricePane extends StatelessWidget {
  const _PremiumPricePane({
    required this.priceState,
    required this.subscription,
    required this.checkoutPhase,
    required this.onUpgrade,
  });

  final _PremiumPriceState priceState;
  final SettingsSubscription? subscription;
  final PremiumCheckoutPhase checkoutPhase;
  final ValueChanged<SettingsPlan> onUpgrade;

  bool get _isPremiumActive =>
      checkoutPhase == PremiumCheckoutPhase.success ||
      (subscription?.isPremium == true && subscription?.isActive == true) ||
      authSessionStore.user?.subscriptionTier == SubscriptionTier.premium;

  bool get _isProcessing =>
      checkoutPhase == PremiumCheckoutPhase.creatingOrder ||
      checkoutPhase == PremiumCheckoutPhase.awaitingPayment ||
      checkoutPhase == PremiumCheckoutPhase.verifying;

  String get _buttonText {
    if (_isPremiumActive) return 'Premium Active';
    switch (checkoutPhase) {
      case PremiumCheckoutPhase.creatingOrder:
        return 'Preparing your order…';
      case PremiumCheckoutPhase.awaitingPayment:
        return 'Complete payment…';
      case PremiumCheckoutPhase.verifying:
        return 'Verifying payment…';
      default:
        return priceState.buttonText;
    }
  }

  String get _statusText {
    if (_isPremiumActive) {
      final periodEnd = subscription?.currentPeriodEnd;
      final renews = subscription?.cancelAtPeriodEnd == true
          ? 'Active until'
          : 'Renews on';
      return periodEnd == null
          ? 'Your Premium membership is active.'
          : 'Your Premium membership is active. '
                '$renews ${_formatDate(periodEnd)}.';
    }
    if (checkoutPhase == PremiumCheckoutPhase.verifying) {
      return 'Confirming your payment with our server…';
    }
    return priceState.statusText;
  }

  @override
  Widget build(BuildContext context) {
    final plan = priceState.plan;
    final VoidCallback? onPressed =
        plan != null &&
            !_isPremiumActive &&
            !_isProcessing &&
            priceState.canUpgrade
        ? () => onUpgrade(plan)
        : null;
    return Container(
      padding: const EdgeInsets.fromLTRB(32, 32, 32, 36),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F2A39), _PremiumColors.panel],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _PremiumBadge(),
          const SizedBox(height: 42),
          Text(
            '3.4x',
            style: TextStyle(
              color: _PremiumColors.accent,
              fontSize: _responsiveMetricSize(context),
              fontWeight: FontWeight.w700,
              height: 0.95,
              letterSpacing: 0,
              fontFamily: _PremiumFonts.heading,
              fontFamilyFallback: _PremiumFonts.headingFallback,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Premium members are 3.4x more likely to land a brand deal on average.',
            style: _PremiumText.statBody,
          ),
          const SizedBox(height: 42),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 330),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 58,
                    child: FilledButton(
                      onPressed: onPressed,
                      style: FilledButton.styleFrom(
                        backgroundColor: _isPremiumActive
                            ? _PremiumColors.accent.withValues(alpha: 0.22)
                            : _PremiumColors.button,
                        disabledBackgroundColor: _isPremiumActive
                            ? _PremiumColors.accent.withValues(alpha: 0.22)
                            : _PremiumColors.button.withValues(alpha: 0.45),
                        foregroundColor: Colors.white,
                        disabledForegroundColor: _isPremiumActive
                            ? _PremiumColors.accent
                            : Colors.white70,
                        elevation: _isPremiumActive ? 0 : 8,
                        shadowColor: _PremiumColors.button.withValues(
                          alpha: 0.28,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                        textStyle: _PremiumText.button,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (_isProcessing) ...[
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white70,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],
                          if (_isPremiumActive && !_isProcessing) ...[
                            const Icon(
                              Icons.check_circle_rounded,
                              size: 20,
                              color: _PremiumColors.accent,
                            ),
                            const SizedBox(width: 8),
                          ],
                          Flexible(
                            child: Text(
                              _buttonText,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: _PremiumColors.muted,
                        letterSpacing: 0,
                        fontFamily: _PremiumFonts.sans,
                        fontFamilyFallback: _PremiumFonts.sansFallback,
                      ),
                      children: [
                        TextSpan(
                          text: priceState.priceText,
                          style: _PremiumText.price,
                        ),
                        if (priceState.showMonthlySuffix)
                          TextSpan(text: ' / month', style: _PremiumText.month),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _statusText,
                    textAlign: TextAlign.center,
                    style: _PremiumText.caption,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.lock_outline_rounded,
                        color: _PremiumColors.muted,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Secure checkout',
                        style: AppTextStyles.labelMedium.copyWith(
                          color: _PremiumColors.muted,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0,
                          fontFamily: _PremiumFonts.sans,
                          fontFamilyFallback: _PremiumFonts.sansFallback,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static double _responsiveMetricSize(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < 360) return 68;
    return 80;
  }
}

class _PremiumBadge extends StatelessWidget {
  const _PremiumBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: _PremiumColors.accent.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.auto_awesome_rounded,
            color: _PremiumColors.accent,
            size: 17,
          ),
          const SizedBox(width: 7),
          Text(
            'PREMIUM',
            style: AppTextStyles.labelMedium.copyWith(
              color: _PremiumColors.accent,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.8,
              fontFamily: _PremiumFonts.sans,
              fontFamilyFallback: _PremiumFonts.sansFallback,
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumBenefitsPane extends StatelessWidget {
  const _PremiumBenefitsPane();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(32, 36, 32, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _BenefitSection(
            title: 'Get discovered and contacted faster',
            body:
                'Make your profile stand out to top brands and agencies actively searching for creators.',
            items: [
              'Priority ranking in brand discovery searches',
              "See who's viewed your profile in the last 30 days",
              'Unlock your full interactive Media Kit',
            ],
          ),
          SizedBox(height: 32),
          _BenefitSection(
            title: 'Take control of your outreach',
            body:
                "Don't wait for brands to find you. Pitch your ideas directly to decision makers.",
            items: [
              'Directly message any brand or agency on the platform',
              'View complete agency rosters (unblur all names)',
              'Priority access to high-budget campaigns',
            ],
          ),
          SizedBox(height: 32),
          _BenefitSection(
            title: 'Grow your professional brand',
            body:
                'Access tools that help you present yourself as a top-tier creator.',
            items: [
              'Premium profile badge',
              'Advanced audience insights dashboard',
            ],
          ),
        ],
      ),
    );
  }
}

class _BenefitSection extends StatelessWidget {
  const _BenefitSection({
    required this.title,
    required this.body,
    required this.items,
  });

  final String title;
  final String body;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: _PremiumText.sectionTitle),
        const SizedBox(height: 10),
        Text(body, style: _PremiumText.body),
        const SizedBox(height: 20),
        for (final item in items) ...[
          _BenefitRow(text: item),
          if (item != items.last) const SizedBox(height: 15),
        ],
      ],
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 21,
          height: 21,
          margin: const EdgeInsets.only(top: 2),
          decoration: BoxDecoration(
            color: _PremiumColors.accent.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_circle_rounded,
            color: _PremiumColors.accent,
            size: 17,
          ),
        ),
        const SizedBox(width: 13),
        Expanded(child: Text(text, style: _PremiumText.benefit)),
      ],
    );
  }
}

class _PremiumFaqSection extends StatelessWidget {
  const _PremiumFaqSection();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: _PremiumColors.panel,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: _PremiumColors.border),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(32, 32, 32, 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Frequently asked questions',
                    style: _PremiumText.faqTitle,
                  ),
                  const SizedBox(height: 24),
                  const Divider(height: 1, color: _PremiumColors.border),
                  const SizedBox(height: 26),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 640;
                      final children = _faqItems
                          .map((item) => _FaqItem(item: item))
                          .toList(growable: false);
                      if (!isWide) {
                        return Column(
                          children: [
                            for (
                              var index = 0;
                              index < children.length;
                              index++
                            ) ...[
                              children[index],
                              if (index != children.length - 1)
                                const SizedBox(height: 24),
                            ],
                          ],
                        );
                      }

                      return Wrap(
                        spacing: 46,
                        runSpacing: 32,
                        children: [
                          for (final child in children)
                            SizedBox(
                              width: (constraints.maxWidth - 46) / 2,
                              child: child,
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FaqItem extends StatelessWidget {
  const _FaqItem({required this.item});

  final _Faq item;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(item.question, style: _PremiumText.question),
        const SizedBox(height: 12),
        Text(item.answer, style: _PremiumText.body),
      ],
    );
  }
}

class _PremiumPriceState {
  const _PremiumPriceState({
    required this.priceText,
    required this.statusText,
    required this.buttonText,
    required this.showMonthlySuffix,
    required this.canUpgrade,
    this.plan,
  });

  final String priceText;
  final String statusText;
  final String buttonText;
  final bool showMonthlySuffix;
  final bool canUpgrade;

  /// The plan resolved from the API for the current user's role.
  final SettingsPlan? plan;

  factory _PremiumPriceState.fromSnapshot(
    AsyncSnapshot<List<SettingsPlan>> snapshot, {
    required SystemRole role,
  }) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const _PremiumPriceState(
        priceText: 'Loading price',
        statusText: 'Plan price is loading.',
        buttonText: 'Upgrade to Premium',
        showMonthlySuffix: false,
        canUpgrade: false,
      );
    }

    if (snapshot.hasError) {
      return const _PremiumPriceState(
        priceText: 'Price unavailable',
        statusText: 'Could not load Premium pricing. Try again later.',
        buttonText: 'Pricing unavailable',
        showMonthlySuffix: false,
        canUpgrade: false,
      );
    }

    final audience = _planAudienceForRole(role);
    final plan = _firstMatchingPremiumPlan(snapshot.data, audience: audience);
    if (plan == null) {
      return const _PremiumPriceState(
        priceText: 'Price unavailable',
        statusText: 'Premium pricing is unavailable right now.',
        buttonText: 'Pricing unavailable',
        showMonthlySuffix: false,
        canUpgrade: false,
      );
    }

    return _PremiumPriceState(
      priceText: _formatInr(plan.priceInr),
      statusText: 'Cancel anytime, for any reason.',
      buttonText: 'Upgrade to Premium',
      showMonthlySuffix: true,
      canUpgrade: true,
      plan: plan,
    );
  }
}

class _PremiumText {
  const _PremiumText._();

  static final logo = AppTextStyles.titleLarge.copyWith(
    color: _PremiumColors.text,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    fontFamily: _PremiumFonts.heading,
    fontFamilyFallback: _PremiumFonts.headingFallback,
  );

  static final navLink = AppTextStyles.labelLarge.copyWith(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    fontFamily: _PremiumFonts.sans,
    fontFamilyFallback: _PremiumFonts.sansFallback,
  );

  static TextStyle hero(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return AppTextStyles.headlineLarge.copyWith(
      color: _PremiumColors.text,
      fontSize: width < 360
          ? 28
          : width < 520
          ? 30
          : 36,
      fontWeight: FontWeight.w700,
      height: 1.15,
      letterSpacing: 0,
      fontFamily: _PremiumFonts.heading,
      fontFamilyFallback: _PremiumFonts.headingFallback,
    );
  }

  static final sectionTitle = AppTextStyles.titleLarge.copyWith(
    color: _PremiumColors.text,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    height: 1.2,
    fontFamily: _PremiumFonts.sans,
    fontFamilyFallback: _PremiumFonts.sansFallback,
  );

  static final faqTitle = AppTextStyles.headlineSmall.copyWith(
    color: _PremiumColors.text,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    height: 1.15,
    fontFamily: _PremiumFonts.heading,
    fontFamilyFallback: _PremiumFonts.headingFallback,
  );

  static final question = AppTextStyles.titleMedium.copyWith(
    color: _PremiumColors.text,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.3,
    fontFamily: _PremiumFonts.sans,
    fontFamilyFallback: _PremiumFonts.sansFallback,
  );

  static final body = AppTextStyles.bodyLarge.copyWith(
    color: _PremiumColors.muted,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    height: 1.55,
    fontFamily: _PremiumFonts.sans,
    fontFamilyFallback: _PremiumFonts.sansFallback,
  );

  static final statBody = AppTextStyles.titleMedium.copyWith(
    color: _PremiumColors.textSoft,
    fontSize: 20,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    height: 1.5,
    fontFamily: _PremiumFonts.sans,
    fontFamilyFallback: _PremiumFonts.sansFallback,
  );

  static final benefit = AppTextStyles.bodyLarge.copyWith(
    color: _PremiumColors.textSoft,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    height: 1.35,
    fontFamily: _PremiumFonts.sans,
    fontFamilyFallback: _PremiumFonts.sansFallback,
  );

  static final button = AppTextStyles.titleMedium.copyWith(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    fontFamily: _PremiumFonts.sans,
    fontFamilyFallback: _PremiumFonts.sansFallback,
  );

  static final price = AppTextStyles.titleMedium.copyWith(
    color: _PremiumColors.text,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    fontFamily: _PremiumFonts.sans,
    fontFamilyFallback: _PremiumFonts.sansFallback,
  );

  static final month = AppTextStyles.bodyMedium.copyWith(
    color: _PremiumColors.muted,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    fontFamily: _PremiumFonts.sans,
    fontFamilyFallback: _PremiumFonts.sansFallback,
  );

  static final caption = AppTextStyles.bodySmall.copyWith(
    color: _PremiumColors.subtle,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    fontFamily: _PremiumFonts.sans,
    fontFamilyFallback: _PremiumFonts.sansFallback,
  );
}

class _PremiumFonts {
  const _PremiumFonts._();

  static const sans = 'Avenir Next';
  static const sansFallback = ['Avenir', 'Inter', 'Roboto', 'sans-serif'];
  static const heading = 'Iowan Old Style';
  static const headingFallback = [
    'Palatino Linotype',
    'Book Antiqua',
    'Palatino',
    'serif',
  ];
}

class _PremiumColors {
  const _PremiumColors._();

  static const background = Color(0xFF020617);
  static const panel = Color(0xFF111A2B);
  static const border = Color(0xFF1D2A3E);
  static const hairline = Color(0xFF172033);
  static const accent = Color(0xFF19D3EA);
  static const button = Color(0xFF0FA3C1);
  static const text = Color(0xFFF4F7FB);
  static const textSoft = Color(0xFFC1CAD8);
  static const muted = Color(0xFF8E9AB0);
  static const subtle = Color(0xFF758398);
}

class _AvatarSpec {
  const _AvatarSpec(this.color, this.label);

  final Color color;
  final String label;
}

class _Faq {
  const _Faq({required this.question, required this.answer});

  final String question;
  final String answer;
}

String _planAudienceForRole(SystemRole role) =>
    role == SystemRole.creator ? 'creator' : 'business';

SettingsPlan? _firstMatchingPremiumPlan(
  List<SettingsPlan>? plans, {
  required String audience,
}) {
  if (plans == null) return null;
  for (final plan in plans) {
    if (plan.tier.toUpperCase() == 'PREMIUM' &&
        plan.audience.toLowerCase() == audience) {
      return plan;
    }
  }
  return null;
}

/// Payment summary shown before initiating the Razorpay checkout.
class _PaymentSummarySheet extends StatelessWidget {
  const _PaymentSummarySheet({required this.plan});

  final SettingsPlan plan;

  static Future<bool?> show(BuildContext context, {required SettingsPlan plan}) {
    appAnalytics.track(PremiumEvents.summaryViewed, {'tier': plan.tier});
    return showModalBottomSheet<bool>(
      context: context,
      backgroundColor: _PremiumColors.panel,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _PaymentSummarySheet(plan: plan),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          20,
          24,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: _PremiumColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('Payment summary', style: _PremiumText.sectionTitle),
            const SizedBox(height: 6),
            Text(
              'Review your plan before continuing to the secure Razorpay '
              'checkout.',
              style: _PremiumText.body,
            ),
            const SizedBox(height: 22),
            _summaryRow('Plan', '${plan.label} (Premium)'),
            _summaryRow('Billing', 'Monthly · cancel anytime'),
            _summaryRow('Currency', 'INR'),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, color: _PremiumColors.border),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Total due today', style: _PremiumText.question),
                Text(
                  '${_formatInr(plan.priceInr)} / month',
                  style: _PremiumText.price,
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: _PremiumColors.button,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                  textStyle: _PremiumText.button,
                ),
                child: const Text('Proceed to payment'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                style: TextButton.styleFrom(
                  foregroundColor: _PremiumColors.muted,
                ),
                child: const Text('Not now'),
              ),
            ),
            const SizedBox(height: 4),
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    color: _PremiumColors.subtle,
                    size: 15,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Payments are processed securely by Razorpay.',
                    style: _PremiumText.caption,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: _PremiumText.body),
          const SizedBox(width: 16),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: _PremiumText.benefit,
            ),
          ),
        ],
      ),
    );
  }
}

const _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String _formatDate(DateTime date) {
  final local = date.toLocal();
  return '${local.day} ${_monthNames[local.month - 1]} ${local.year}';
}

String _formatInr(int amount) {
  final negative = amount < 0;
  final raw = amount.abs().toString();
  if (raw.length <= 3) return '${negative ? '-' : ''}\u20B9$raw';

  final lastThree = raw.substring(raw.length - 3);
  var remaining = raw.substring(0, raw.length - 3);
  final groups = <String>[];
  while (remaining.length > 2) {
    groups.insert(0, remaining.substring(remaining.length - 2));
    remaining = remaining.substring(0, remaining.length - 2);
  }
  if (remaining.isNotEmpty) groups.insert(0, remaining);
  return '${negative ? '-' : ''}\u20B9${groups.join(',')},$lastThree';
}

const _faqItems = [
  _Faq(
    question: 'What happens after I upgrade?',
    answer:
        'Your profile immediately receives the Premium badge and priority ranking. You will instantly gain access to your Media Kit and the ability to directly message brands.',
  ),
  _Faq(
    question: 'Can I cancel my subscription later?',
    answer:
        'Yes. You can upgrade or cancel anytime from your settings page. When you cancel, you will lose your Premium features at the end of your billing cycle.',
  ),
  _Faq(
    question: 'How does priority discovery work?',
    answer:
        'When brands search for creators matching your niche, your profile receives a ranking boost, making you significantly more likely to be viewed and contacted.',
  ),
  _Faq(
    question: 'Are there any hidden fees?',
    answer:
        'No. Your Premium subscription covers all listed features. There are no additional transaction fees or hidden costs.',
  ),
];
