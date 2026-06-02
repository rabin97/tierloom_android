import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import 'data/auth_api_service.dart';
import 'data/auth_session_store.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _authApi = AuthApiService();
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _passwordFocus = FocusNode();

  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _serverError;

  @override
  void dispose() {
    _authApi.close();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) => _AuthValidators.email(value);

  String? _validatePassword(String? value) =>
      _AuthValidators.loginPassword(value);

  Future<void> _handleSignIn() async {
    setState(() => _serverError = null);
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);
    try {
      final session = await _authApi.signIn(
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
      );
      authSessionStore.setSession(session);
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);
    } catch (error) {
      if (mounted) {
        setState(() => _serverError = error.toString());
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _openSignUp() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const SignUpScreen()));
  }

  void _openForgotPassword() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      card: _AuthCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _AuthCardHeader(
              title: 'Sign in to your account',
              subtitle: 'Enter your credentials to access your workspace.',
            ),
            if (_serverError != null) ...[
              const SizedBox(height: AppSpacing.md),
              _AuthBanner.error(
                title: 'Sign-in failed',
                message: _serverError!,
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _FormLabel(label: 'Email address'),
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    autofillHints: const [AutofillHints.email],
                    enabled: !_isLoading,
                    validator: _validateEmail,
                    onFieldSubmitted: (_) =>
                        FocusScope.of(context).requestFocus(_passwordFocus),
                    style: _fieldTextStyle(context),
                    decoration: _authInputDecoration(
                      context,
                      hint: 'you@company.com',
                      prefixIcon: Icons.mail_outline_rounded,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const _FormLabel(label: 'Password'),
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: _passwordCtrl,
                    focusNode: _passwordFocus,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    enabled: !_isLoading,
                    validator: _validatePassword,
                    onFieldSubmitted: (_) => _handleSignIn(),
                    style: _fieldTextStyle(context),
                    decoration: _authInputDecoration(
                      context,
                      hint: 'Enter your password',
                      prefixIcon: Icons.lock_outline_rounded,
                      suffixIcon: _PasswordVisibilityButton(
                        obscurePassword: _obscurePassword,
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _isLoading ? null : _openForgotPassword,
                      style: _authTextButtonStyle,
                      child: const _SecondaryActionText('Forgot password?'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _AuthPrimaryButton(
                    label: 'Sign in to Tierloom',
                    icon: Icons.arrow_forward_rounded,
                    isLoading: _isLoading,
                    onPressed: _handleSignIn,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      footer: _AuthFooter(
        prompt: "Don't have an account?",
        action: 'Create one now',
        onTap: _openSignUp,
      ),
    );
  }
}

enum _SignupRole { creator, brand }

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _companyNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();
  final _lastNameFocus = FocusNode();
  final _companyNameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _usernameFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmPasswordFocus = FocusNode();

  _SignupRole? _selectedRole;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _acceptTerms = false;
  bool _isLoading = false;
  String? _termsError;
  String? _serverError;

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _companyNameCtrl.dispose();
    _emailCtrl.dispose();
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    _lastNameFocus.dispose();
    _companyNameFocus.dispose();
    _emailFocus.dispose();
    _usernameFocus.dispose();
    _passwordFocus.dispose();
    _confirmPasswordFocus.dispose();
    super.dispose();
  }

  void _selectRole(_SignupRole role) {
    setState(() {
      _selectedRole = role;
      _serverError = null;
      _termsError = null;
    });
  }

  void _clearRole() {
    setState(() {
      _selectedRole = null;
      _serverError = null;
      _termsError = null;
    });
  }

  Future<void> _handleCreateAccount() async {
    setState(() {
      _serverError = null;
      _termsError = null;
    });

    final isValid = _formKey.currentState!.validate();
    if (!_acceptTerms) {
      setState(() => _termsError = 'You need to accept the terms to continue.');
    }
    if (!isValid || !_acceptTerms) return;

    setState(() => _isLoading = true);
    try {
      await Future.delayed(const Duration(milliseconds: 1500));
    } catch (_) {
      if (mounted) {
        setState(
          () => _serverError =
              'We could not create your account. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = _selectedRole;

    if (role == null) {
      return _AuthScaffold(
        card: _AuthCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _AuthCardHeader(
                title: 'Start your Tierloom workspace',
                subtitle:
                    'Choose how you want to work before creating your account.',
              ),
              const SizedBox(height: AppSpacing.lg),
              _SignupRoleCard(
                title: 'Join as a Creator',
                description:
                    'Showcase your portfolio, verify audience metrics, manage campaign deliverables, and access payouts.',
                action: 'Create Creator Account',
                icon: Icons.star_outline_rounded,
                onTap: () => _selectRole(_SignupRole.creator),
              ),
              const SizedBox(height: AppSpacing.md),
              _SignupRoleCard(
                title: 'Join as a Brand',
                description:
                    'Create team workspaces, build briefs, post campaign opportunities, review work, and settle payments.',
                action: 'Create Brand Account',
                icon: Icons.business_outlined,
                onTap: () => _selectRole(_SignupRole.brand),
              ),
            ],
          ),
        ),
        footer: _AuthFooter(
          prompt: 'Already have an account?',
          action: 'Sign in',
          onTap: () => _goBackToSignIn(context),
        ),
      );
    }

    final isBrand = role == _SignupRole.brand;

    return _AuthScaffold(
      card: _AuthCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _AuthCardHeader(
              title: 'Register as a ${isBrand ? 'Brand' : 'Creator'}',
              subtitle: 'Enter your details to create your workspace.',
              trailing: TextButton(
                onPressed: _isLoading ? null : _clearRole,
                style: _authTextButtonStyle,
                child: Text(
                  'Change role',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            if (_serverError != null) ...[
              const SizedBox(height: AppSpacing.md),
              _AuthBanner.error(
                title: 'Sign-up failed',
                message: _serverError!,
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isBrand) ...[
                    const _FormLabel(label: 'Company name'),
                    const SizedBox(height: AppSpacing.sm),
                    TextFormField(
                      controller: _companyNameCtrl,
                      focusNode: _companyNameFocus,
                      keyboardType: TextInputType.name,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.organizationName],
                      enabled: !_isLoading,
                      validator: _AuthValidators.companyName,
                      onFieldSubmitted: (_) =>
                          FocusScope.of(context).requestFocus(_emailFocus),
                      style: _fieldTextStyle(context),
                      decoration: _authInputDecoration(
                        context,
                        hint: 'e.g. Acme Corp',
                        prefixIcon: Icons.business_outlined,
                      ),
                    ),
                  ] else ...[
                    const _FormLabel(label: 'First name'),
                    const SizedBox(height: AppSpacing.sm),
                    TextFormField(
                      controller: _firstNameCtrl,
                      keyboardType: TextInputType.name,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.givenName],
                      enabled: !_isLoading,
                      validator: _AuthValidators.firstName,
                      onFieldSubmitted: (_) =>
                          FocusScope.of(context).requestFocus(_lastNameFocus),
                      style: _fieldTextStyle(context),
                      decoration: _authInputDecoration(
                        context,
                        hint: 'e.g. John',
                        prefixIcon: Icons.person_outline_rounded,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const _FormLabel(label: 'Last name'),
                    const SizedBox(height: AppSpacing.sm),
                    TextFormField(
                      controller: _lastNameCtrl,
                      focusNode: _lastNameFocus,
                      keyboardType: TextInputType.name,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.familyName],
                      enabled: !_isLoading,
                      validator: _AuthValidators.lastName,
                      onFieldSubmitted: (_) =>
                          FocusScope.of(context).requestFocus(_emailFocus),
                      style: _fieldTextStyle(context),
                      decoration: _authInputDecoration(
                        context,
                        hint: 'e.g. Doe',
                        prefixIcon: Icons.badge_outlined,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  const _FormLabel(label: 'Email'),
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: _emailCtrl,
                    focusNode: _emailFocus,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    autofillHints: const [AutofillHints.email],
                    enabled: !_isLoading,
                    validator: _AuthValidators.email,
                    onFieldSubmitted: (_) =>
                        FocusScope.of(context).requestFocus(_passwordFocus),
                    style: _fieldTextStyle(context),
                    decoration: _authInputDecoration(
                      context,
                      hint: 'you@example.com',
                      prefixIcon: Icons.mail_outline_rounded,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const _FormLabel(label: 'Username'),
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: _usernameCtrl,
                    focusNode: _usernameFocus,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    enableSuggestions: false,
                    autofillHints: const [AutofillHints.username],
                    enabled: !_isLoading,
                    validator: _AuthValidators.username,
                    onFieldSubmitted: (_) =>
                        FocusScope.of(context).requestFocus(_passwordFocus),
                    style: _fieldTextStyle(context),
                    decoration: _authInputDecoration(
                      context,
                      hint: isBrand ? 'e.g. acmecorp' : 'e.g. johndoe',
                      prefixIcon: Icons.alternate_email_rounded,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const _FormLabel(label: 'Password'),
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: _passwordCtrl,
                    focusNode: _passwordFocus,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.newPassword],
                    enabled: !_isLoading,
                    validator: _AuthValidators.password,
                    onFieldSubmitted: (_) => FocusScope.of(
                      context,
                    ).requestFocus(_confirmPasswordFocus),
                    style: _fieldTextStyle(context),
                    decoration: _authInputDecoration(
                      context,
                      hint: '••••••••',
                      prefixIcon: Icons.lock_outline_rounded,
                      suffixIcon: _PasswordVisibilityButton(
                        obscurePassword: _obscurePassword,
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const _FormLabel(label: 'Confirm password'),
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: _confirmPasswordCtrl,
                    focusNode: _confirmPasswordFocus,
                    obscureText: _obscureConfirmPassword,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.newPassword],
                    enabled: !_isLoading,
                    validator: (value) => _AuthValidators.confirmPassword(
                      value,
                      _passwordCtrl.text,
                    ),
                    onFieldSubmitted: (_) => _handleCreateAccount(),
                    style: _fieldTextStyle(context),
                    decoration: _authInputDecoration(
                      context,
                      hint: '••••••••',
                      prefixIcon: Icons.verified_user_outlined,
                      suffixIcon: _PasswordVisibilityButton(
                        obscurePassword: _obscureConfirmPassword,
                        onPressed: () => setState(
                          () => _obscureConfirmPassword =
                              !_obscureConfirmPassword,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _TermsAcceptance(
                    value: _acceptTerms,
                    error: _termsError,
                    onChanged: _isLoading
                        ? null
                        : (value) => setState(() {
                            _acceptTerms = value ?? false;
                            if (_acceptTerms) _termsError = null;
                          }),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _AuthPrimaryButton(
                    label: 'Create account',
                    icon: Icons.arrow_forward_rounded,
                    isLoading: _isLoading,
                    onPressed: _handleCreateAccount,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      footer: _AuthFooter(
        prompt: 'Already have an account?',
        action: 'Sign in',
        onTap: () => _goBackToSignIn(context),
      ),
    );
  }
}

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();

  bool _isLoading = false;
  bool _sent = false;
  String? _serverError;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleResetPassword() async {
    setState(() {
      _serverError = null;
      _sent = false;
    });
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      await Future.delayed(const Duration(milliseconds: 1200));
      if (mounted) setState(() => _sent = true);
    } catch (_) {
      if (mounted) {
        setState(
          () => _serverError =
              'We could not send the reset link. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      card: _AuthCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _AuthCardHeader(
              title: 'Forgot password',
              subtitle: 'Enter your email to receive a secure magic link.',
            ),
            if (_serverError != null) ...[
              const SizedBox(height: AppSpacing.md),
              _AuthBanner.error(title: 'Reset failed', message: _serverError!),
            ],
            if (_sent) ...[
              const SizedBox(height: AppSpacing.md),
              const _AuthBanner.success(
                title: 'Check your email',
                message: 'Forgot-password instructions sent successfully.',
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _FormLabel(label: 'Email address'),
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    autocorrect: false,
                    autofillHints: const [AutofillHints.email],
                    enabled: !_isLoading,
                    validator: _AuthValidators.email,
                    onFieldSubmitted: (_) => _handleResetPassword(),
                    style: _fieldTextStyle(context),
                    decoration: _authInputDecoration(
                      context,
                      hint: 'you@company.com',
                      prefixIcon: Icons.mail_outline_rounded,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _AuthPrimaryButton(
                    label: 'Send Magic Link',
                    icon: Icons.arrow_forward_rounded,
                    isLoading: _isLoading,
                    onPressed: _handleResetPassword,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      footer: _AuthFooter(
        prompt: '',
        action: 'Back to login',
        onTap: () => _goBackToSignIn(context),
      ),
    );
  }
}

class _AuthScaffold extends StatelessWidget {
  final Widget card;
  final Widget footer;

  const _AuthScaffold({required this.card, required this.footer});

  @override
  Widget build(BuildContext context) {
    final colors = _AuthColors.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: colors.systemOverlayStyle,
      child: Scaffold(
        backgroundColor: colors.background,
        body: Stack(
          children: [
            Positioned.fill(child: _AuthBackground(colors: colors)),
            SafeArea(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.pagePadding,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 64),
                    const _LogoHeader(),
                    const SizedBox(height: 40),
                    card,
                    const SizedBox(height: 28),
                    footer,
                    const SizedBox(height: 48),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuthBackground extends StatelessWidget {
  final _AuthColors colors;

  const _AuthBackground({required this.colors});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _AuthBackgroundPainter(colors),
      child: const SizedBox.expand(),
    );
  }
}

class _AuthBackgroundPainter extends CustomPainter {
  final _AuthColors colors;

  const _AuthBackgroundPainter(this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors.pageGradient,
        ).createShader(rect),
    );

    _paintRadialWash(
      canvas,
      size,
      center: Offset(size.width * -0.08, size.height * 0.05),
      radius: size.shortestSide * 0.9,
      color: colors.cyanWash,
    );
    _paintRadialWash(
      canvas,
      size,
      center: Offset(size.width * 1.04, size.height * 0.08),
      radius: size.shortestSide * 0.72,
      color: colors.amberWash,
    );
    _paintRadialWash(
      canvas,
      size,
      center: Offset(size.width * 0.18, size.height * 0.72),
      radius: size.shortestSide * 0.82,
      color: colors.purpleWash,
    );

    final gridPaint = Paint()
      ..color = colors.gridLine
      ..strokeWidth = 1;
    const step = 72.0;

    for (var x = 0.0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = 0.0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  void _paintRadialWash(
    Canvas canvas,
    Size size, {
    required Offset center,
    required double radius,
    required Color color,
  }) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  @override
  bool shouldRepaint(covariant _AuthBackgroundPainter oldDelegate) {
    return oldDelegate.colors != colors;
  }
}

class _LogoHeader extends StatelessWidget {
  const _LogoHeader();

  @override
  Widget build(BuildContext context) {
    final colors = _AuthColors.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Image.asset(
          'assets/brand/tierloom-mark.png',
          width: 44,
          height: 44,
          filterQuality: FilterQuality.high,
          semanticLabel: 'Tierloom logo',
        ),
        const SizedBox(width: 10),
        Text(
          'Tierloom',
          style: AppTextStyles.headlineSmall.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _AuthCard extends StatelessWidget {
  final Widget child;

  const _AuthCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final colors = _AuthColors.of(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: colors.cardGradient,
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: colors.cardBorder, width: 0.5),
              boxShadow: [
                BoxShadow(
                  color: colors.shadow,
                  blurRadius: 60,
                  offset: const Offset(0, 24),
                ),
              ],
            ),
          ),
          Positioned(
            right: -72,
            top: -56,
            width: 210,
            height: 210,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.primary.withValues(
                      alpha: colors.isLight ? 0.16 : 0.08,
                    ),
                    AppColors.primary.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: -64,
            bottom: -52,
            width: 190,
            height: 190,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.warningLight.withValues(
                      alpha: colors.isLight ? 0.14 : 0.06,
                    ),
                    AppColors.warningLight.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: CustomPaint(painter: _AuthCardGridPainter(colors)),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: colors.innerHighlight, width: 0.7),
                ),
              ),
            ),
          ),
          Padding(padding: const EdgeInsets.all(AppSpacing.lg), child: child),
        ],
      ),
    );
  }
}

class _AuthCardGridPainter extends CustomPainter {
  final _AuthColors colors;

  const _AuthCardGridPainter(this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = colors.cardGridLine
      ..strokeWidth = 1;
    const step = 72.0;

    for (var x = 0.0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _AuthCardGridPainter oldDelegate) {
    return oldDelegate.colors != colors;
  }
}

class _AuthCardHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? trailing;

  const _AuthCardHeader({
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final colors = _AuthColors.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTextStyles.headlineSmall.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: AppTextStyles.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: AppSpacing.sm),
          trailing!,
        ],
      ],
    );
  }
}

class _FormLabel extends StatelessWidget {
  final String label;

  const _FormLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = _AuthColors.of(context);

    return Text(
      label,
      style: AppTextStyles.labelMedium.copyWith(
        color: colors.textSecondary,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

class _PasswordVisibilityButton extends StatelessWidget {
  final bool obscurePassword;
  final VoidCallback onPressed;

  const _PasswordVisibilityButton({
    required this.obscurePassword,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = _AuthColors.of(context);

    return IconButton(
      icon: Icon(
        obscurePassword
            ? Icons.visibility_outlined
            : Icons.visibility_off_outlined,
        size: 20,
        color: colors.textTertiary,
      ),
      tooltip: obscurePassword ? 'Show password' : 'Hide password',
      onPressed: onPressed,
    );
  }
}

class _AuthPrimaryButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isLoading;
  final VoidCallback onPressed;

  const _AuthPrimaryButton({
    required this.label,
    required this.icon,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: isLoading ? 0.08 : 0.16),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: SizedBox(
        height: 52,
        child: ElevatedButton(
          onPressed: isLoading ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.onPrimary,
            disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.55),
            disabledForegroundColor: AppColors.onPrimary.withValues(alpha: 0.7),
            elevation: 0,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            textStyle: AppTextStyles.labelLarge.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          child: isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.onPrimary,
                    ),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(icon, size: 18),
                  ],
                ),
        ),
      ),
    );
  }
}

class _AuthBanner extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final bool isSuccess;

  const _AuthBanner.error({required this.title, required this.message})
    : icon = Icons.error_outline_rounded,
      isSuccess = false;

  const _AuthBanner.success({required this.title, required this.message})
    : icon = Icons.check_circle_outline_rounded,
      isSuccess = true;

  @override
  Widget build(BuildContext context) {
    final colors = _AuthColors.of(context);
    final accent = isSuccess
        ? (colors.isLight ? AppColors.successLight : AppColors.successDark)
        : (colors.isLight ? AppColors.errorLight : AppColors.errorDark);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: colors.isLight ? 0.08 : 0.12),
        borderRadius: BorderRadius.circular(AppSpacing.sm + 4),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: accent),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: accent.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthFooter extends StatelessWidget {
  final String prompt;
  final String action;
  final VoidCallback onTap;

  const _AuthFooter({
    required this.prompt,
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = _AuthColors.of(context);

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      children: [
        if (prompt.isNotEmpty)
          Text(
            prompt,
            style: AppTextStyles.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
        GestureDetector(
          onTap: onTap,
          child: Text(
            action,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _SignupRoleCard extends StatelessWidget {
  final String title;
  final String description;
  final String action;
  final IconData icon;
  final VoidCallback onTap;

  const _SignupRoleCard({
    required this.title,
    required this.description,
    required this.action,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = _AuthColors.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: colors.roleCard,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: colors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.2),
                  ),
                ),
                child: Icon(icon, color: AppColors.primary, size: 26),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                title,
                style: AppTextStyles.titleLarge.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                description,
                style: AppTextStyles.bodySmall.copyWith(
                  color: colors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      action,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: AppColors.primary,
                    size: 18,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TermsAcceptance extends StatelessWidget {
  final bool value;
  final String? error;
  final ValueChanged<bool?>? onChanged;

  const _TermsAcceptance({
    required this.value,
    required this.error,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = _AuthColors.of(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.roleCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            value: value,
            onChanged: onChanged,
            visualDensity: VisualDensity.compact,
            activeColor: AppColors.primary,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'I accept the platform Terms & Conditions and Privacy Policy.',
                  style: AppTextStyles.labelMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'This lets us create your account and continue into setup.',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.textSecondary,
                    height: 1.45,
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    error!,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: colors.isLight
                          ? AppColors.errorLight
                          : AppColors.errorDark,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SecondaryActionText extends StatelessWidget {
  final String label;

  const _SecondaryActionText(this.label);

  @override
  Widget build(BuildContext context) {
    final colors = _AuthColors.of(context);

    return Text(
      label,
      style: AppTextStyles.bodySmall.copyWith(
        color: colors.textSecondary,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

class _AuthColors {
  final bool isLight;
  final Color background;
  final Color card;
  final Color roleCard;
  final Color inputFill;
  final Color cardBorder;
  final Color inputBorder;
  final Color innerHighlight;
  final Color gridLine;
  final Color cardGridLine;
  final Color cyanWash;
  final Color amberWash;
  final Color purpleWash;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color shadow;
  final List<Color> pageGradient;
  final List<Color> cardGradient;

  const _AuthColors({
    required this.isLight,
    required this.background,
    required this.card,
    required this.roleCard,
    required this.inputFill,
    required this.cardBorder,
    required this.inputBorder,
    required this.innerHighlight,
    required this.gridLine,
    required this.cardGridLine,
    required this.cyanWash,
    required this.amberWash,
    required this.purpleWash,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.shadow,
    required this.pageGradient,
    required this.cardGradient,
  });

  factory _AuthColors.of(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;

    return _AuthColors(
      isLight: isLight,
      background: isLight
          ? AppColors.backgroundLight
          : AppColors.backgroundDark,
      card: isLight ? AppColors.cardLight : const Color(0xFF0F1A2E),
      roleCard: isLight
          ? AppColors.surfaceElevatedLight.withValues(alpha: 0.55)
          : Colors.transparent,
      inputFill: isLight
          ? AppColors.surfaceElevatedLight
          : const Color(0xFF0D1525),
      cardBorder: isLight
          ? AppColors.borderLight.withValues(alpha: 0.8)
          : Colors.white.withValues(alpha: 0.06),
      inputBorder: isLight
          ? AppColors.borderLight.withValues(alpha: 0.9)
          : Colors.white.withValues(alpha: 0.05),
      innerHighlight: isLight
          ? Colors.white.withValues(alpha: 0.55)
          : Colors.white.withValues(alpha: 0.08),
      gridLine: AppColors.textTertiaryLight.withValues(
        alpha: isLight ? 0.026 : 0.045,
      ),
      cardGridLine: AppColors.textTertiaryLight.withValues(
        alpha: isLight ? 0.028 : 0.035,
      ),
      cyanWash: AppColors.secondary.withValues(alpha: isLight ? 0.15 : 0.11),
      amberWash: AppColors.warningLight.withValues(
        alpha: isLight ? 0.12 : 0.08,
      ),
      purpleWash: AppColors.primary.withValues(alpha: isLight ? 0.1 : 0.1),
      textPrimary: isLight
          ? AppColors.textPrimaryLight
          : AppColors.textPrimaryDark,
      textSecondary: isLight
          ? AppColors.textSecondaryLight
          : AppColors.textSecondaryDark,
      textTertiary: isLight
          ? AppColors.textTertiaryLight
          : AppColors.textTertiaryDark,
      shadow: AppColors.black.withValues(alpha: isLight ? 0.08 : 0.35),
      pageGradient: isLight
          ? const [
              AppColors.backgroundLight,
              Color(0xFFF8FAFC),
              Color(0xFFF3F6FB),
            ]
          : const [
              AppColors.backgroundDark,
              Color(0xFF071019),
              Color(0xFF08111C),
            ],
      cardGradient: isLight
          ? const [Color(0xFFFEFCF8), Color(0xFFFBF7F0), Color(0xFFF7F2EB)]
          : const [Color(0xF20F1A2E), Color(0xF20D182B), Color(0xFA0A1220)],
    );
  }

  SystemUiOverlayStyle get systemOverlayStyle {
    final base = isLight
        ? SystemUiOverlayStyle.dark
        : SystemUiOverlayStyle.light;

    return base.copyWith(
      statusBarColor: background,
      systemNavigationBarColor: background,
      systemNavigationBarIconBrightness: isLight
          ? Brightness.dark
          : Brightness.light,
    );
  }
}

class _AuthValidators {
  static String? firstName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'First name is required';
    if (v.length < 2) return 'First name must be at least 2 characters.';
    if (v.length > 50) return 'First name must be 50 characters or fewer.';
    return null;
  }

  static String? lastName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Last name is required';
    if (v.length < 2) return 'Last name must be at least 2 characters.';
    if (v.length > 50) return 'Last name must be 50 characters or fewer.';
    return null;
  }

  static String? companyName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Company name is required';
    if (v.length < 2) return 'Company name must be at least 2 characters.';
    if (v.length > 50) return 'Company name must be 50 characters or fewer.';
    return null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Email address is required';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static String? username(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Username is required';
    if (v.length < 3) return 'Username must be at least 3 characters.';
    if (v.length > 30) return 'Username must be 30 characters or fewer.';
    if (!RegExp(r'^[a-z0-9](?:[a-z0-9._-]{1,28}[a-z0-9])?$').hasMatch(v)) {
      return 'Use lowercase letters, numbers, dots, hyphens, or underscores.';
    }
    return null;
  }

  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) return 'Password is required.';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 8) return 'Password must be at least 8 characters.';
    if (value.length > 100) return 'Password must be 100 characters or fewer.';
    if (!RegExp(
      r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[^A-Za-z\d]).{8,100}$',
    ).hasMatch(value)) {
      return 'Use uppercase, lowercase, a number, and a special character.';
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) return 'Confirm your password';
    if (value != password) return 'Passwords do not match.';
    return null;
  }
}

InputDecoration _authInputDecoration(
  BuildContext context, {
  required String hint,
  required IconData prefixIcon,
  Widget? suffixIcon,
}) {
  final colors = _AuthColors.of(context);
  final errorColor = colors.isLight
      ? AppColors.errorLight
      : AppColors.errorDark;

  return InputDecoration(
    hintText: hint,
    hintStyle: AppTextStyles.bodyMedium.copyWith(color: colors.textTertiary),
    filled: true,
    fillColor: colors.inputFill,
    prefixIcon: Icon(prefixIcon, size: 18, color: colors.textTertiary),
    prefixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 48),
    suffixIcon: suffixIcon,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: 14,
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.sm + 4),
      borderSide: BorderSide(color: colors.inputBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.sm + 4),
      borderSide: BorderSide(color: colors.inputBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.sm + 4),
      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.sm + 4),
      borderSide: BorderSide(color: errorColor),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.sm + 4),
      borderSide: BorderSide(color: errorColor, width: 1.5),
    ),
    errorStyle: AppTextStyles.labelSmall.copyWith(
      color: errorColor,
      height: 1.4,
    ),
  );
}

TextStyle _fieldTextStyle(BuildContext context) {
  final colors = _AuthColors.of(context);

  return AppTextStyles.bodyMedium.copyWith(color: colors.textPrimary);
}

ButtonStyle get _authTextButtonStyle {
  return TextButton.styleFrom(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.xs,
      vertical: AppSpacing.xs,
    ),
    minimumSize: Size.zero,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  );
}

void _goBackToSignIn(BuildContext context) {
  final navigator = Navigator.of(context);
  if (navigator.canPop()) {
    navigator.pop();
    return;
  }

  navigator.pushReplacement(
    MaterialPageRoute(builder: (_) => const LoginScreen()),
  );
}
