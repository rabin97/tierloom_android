import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/app_theme.dart';

// ─────────────────────────────────────────────────────────────────────────────
// LoginScreen
//
// Visually matches the Tierloom web client's login page (dark variant).
// Always rendered in dark mode to stay consistent with the branded design —
// same deep navy background, semi-transparent card, and purple CTA.
// ─────────────────────────────────────────────────────────────────────────────

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const _systemOverlayStyle = SystemUiOverlayStyle(
    statusBarColor: AppColors.backgroundDark,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: AppColors.backgroundDark,
    systemNavigationBarIconBrightness: Brightness.light,
  );

  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _passwordFocus = FocusNode();

  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _serverError;

  // ── Lifecycle ─────────────────────────────────────────────────────────────

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  // ── Validators ────────────────────────────────────────────────────────────

  String? _validateEmail(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Email address is required';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  // ── Actions ───────────────────────────────────────────────────────────────

  Future<void> _handleSignIn() async {
    // Clear any existing server error before re-validating.
    setState(() => _serverError = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      // TODO: Replace with your real auth service call.
      await Future.delayed(const Duration(milliseconds: 1500));
      // On success → navigate to dashboard:
      // if (mounted) Navigator.of(context).pushReplacement(...)
    } catch (_) {
      if (mounted) {
        setState(
          () => _serverError = 'Invalid email or password. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    // Force dark theme regardless of system setting — the login page is
    // always the branded deep-navy experience.
    return Theme(
      data: AppTheme.dark,
      child: Builder(
        builder: (context) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: _systemOverlayStyle,
          child: Scaffold(
            backgroundColor: AppColors.backgroundDark,
            // No AppBar — the login screen is standalone.
            body: SafeArea(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 64),

                    // ── Tierloom Logo ─────────────────────────────────────
                    const _LogoHeader(),

                    const SizedBox(height: 40),

                    // ── Login Card ────────────────────────────────────────
                    _LoginCard(
                      formKey: _formKey,
                      emailCtrl: _emailCtrl,
                      passwordCtrl: _passwordCtrl,
                      passwordFocus: _passwordFocus,
                      obscurePassword: _obscurePassword,
                      isLoading: _isLoading,
                      serverError: _serverError,
                      onTogglePassword: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      onSignIn: _handleSignIn,
                      validateEmail: _validateEmail,
                      validatePassword: _validatePassword,
                    ),

                    const SizedBox(height: 28),

                    // ── Footer ────────────────────────────────────────────
                    const _SignUpFooter(),

                    const SizedBox(height: 48),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _LogoHeader — Mark icon + wordmark
// ─────────────────────────────────────────────────────────────────────────────

class _LogoHeader extends StatelessWidget {
  const _LogoHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // The 1024×1024 RGBA PNG mark from /public/brand/tierloom-mark.png.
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
            color: AppColors.textPrimaryDark,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _LoginCard — The frosted card containing the form
// ─────────────────────────────────────────────────────────────────────────────

class _LoginCard extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController emailCtrl;
  final TextEditingController passwordCtrl;
  final FocusNode passwordFocus;
  final bool obscurePassword;
  final bool isLoading;
  final String? serverError;
  final VoidCallback onTogglePassword;
  final VoidCallback onSignIn;
  final FormFieldValidator<String> validateEmail;
  final FormFieldValidator<String> validatePassword;

  const _LoginCard({
    required this.formKey,
    required this.emailCtrl,
    required this.passwordCtrl,
    required this.passwordFocus,
    required this.obscurePassword,
    required this.isLoading,
    required this.serverError,
    required this.onTogglePassword,
    required this.onSignIn,
    required this.validateEmail,
    required this.validatePassword,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        // Matches web's auth-paper dark card: #0f1a2e background.
        color: const Color(0xFF0F1A2E),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 60,
            offset: const Offset(0, 24),
          ),
        ],
      ),
      padding: const EdgeInsets.all(
        AppSpacing.lg + AppSpacing.sm,
      ), // 24 + 8 = 32
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Heading ─────────────────────────────────────────────────
          Text(
            'Sign in to your account',
            style: AppTextStyles.headlineSmall.copyWith(
              color: AppColors.textPrimaryDark,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Enter your credentials to access your workspace.',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondaryDark,
            ),
          ),

          // ── Error Banner ─────────────────────────────────────────────
          if (serverError != null) ...[
            const SizedBox(height: AppSpacing.md),
            _ErrorBanner(message: serverError!),
          ],

          const SizedBox(height: AppSpacing.lg),

          // ── Form ─────────────────────────────────────────────────────
          Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Email
                _FormLabel(label: 'Email address'),
                const SizedBox(height: AppSpacing.xs),
                TextFormField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  autofillHints: const [AutofillHints.email],
                  enabled: !isLoading,
                  validator: validateEmail,
                  onFieldSubmitted: (_) =>
                      FocusScope.of(context).requestFocus(passwordFocus),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textPrimaryDark,
                  ),
                  decoration: _inputDecoration(
                    hint: 'you@company.com',
                    prefixIcon: Icons.mail_outline_rounded,
                  ),
                ),

                const SizedBox(height: AppSpacing.md),

                // Password
                _FormLabel(label: 'Password'),
                const SizedBox(height: AppSpacing.xs),
                TextFormField(
                  controller: passwordCtrl,
                  focusNode: passwordFocus,
                  obscureText: obscurePassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  enabled: !isLoading,
                  validator: validatePassword,
                  onFieldSubmitted: (_) => onSignIn(),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textPrimaryDark,
                  ),
                  decoration: _inputDecoration(
                    hint: 'Enter your password',
                    prefixIcon: Icons.lock_outline_rounded,
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 20,
                        color: AppColors.textTertiaryDark,
                      ),
                      tooltip: obscurePassword
                          ? 'Show password'
                          : 'Hide password',
                      onPressed: onTogglePassword,
                    ),
                  ),
                ),

                // Forgot password link — right-aligned, under password field
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: isLoading ? null : () {},
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                        vertical: AppSpacing.xs,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'Forgot password?',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondaryDark,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: AppSpacing.md),

                // Sign-in CTA — purple with glow shadow
                _SignInButton(isLoading: isLoading, onPressed: onSignIn),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Shared [InputDecoration] factory for form fields.
  static InputDecoration _inputDecoration({
    required String hint,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTextStyles.bodyMedium.copyWith(
        color: AppColors.textTertiaryDark,
      ),
      // Dark input surface: slightly lighter than the card background.
      filled: true,
      fillColor: const Color(0xFF0D1525),
      prefixIcon: Icon(prefixIcon, size: 18, color: AppColors.textTertiaryDark),
      prefixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 14,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.sm + 4), // 12dp
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.sm + 4),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.sm + 4),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.sm + 4),
        borderSide: const BorderSide(color: AppColors.errorDark),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.sm + 4),
        borderSide: const BorderSide(color: AppColors.errorDark, width: 1.5),
      ),
      errorStyle: AppTextStyles.labelSmall.copyWith(
        color: AppColors.errorDark,
        height: 1.4,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _FormLabel — Small field label above each input
// ─────────────────────────────────────────────────────────────────────────────

class _FormLabel extends StatelessWidget {
  final String label;

  const _FormLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: AppTextStyles.labelMedium.copyWith(
        color: AppColors.textSecondaryDark,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _SignInButton — Full-width purple CTA with glow shadow
// Matches web: bg-primary, rounded-[1rem] (16dp), h-12, glow shadow
// ─────────────────────────────────────────────────────────────────────────────

class _SignInButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onPressed;

  const _SignInButton({required this.isLoading, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: isLoading ? 0.12 : 0.28),
            blurRadius: 24,
            offset: const Offset(0, 8),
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
              : const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Sign in to Tierloom'),
                    SizedBox(width: 8),
                    Icon(Icons.arrow_forward_rounded, size: 18),
                  ],
                ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _ErrorBanner — Server-side error notice
// ─────────────────────────────────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.errorDark.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppSpacing.sm + 4),
        border: Border.all(color: AppColors.errorDark.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: AppColors.errorDark,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sign-in failed',
                  style: AppTextStyles.labelMedium.copyWith(
                    color: AppColors.errorDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.errorDark.withValues(alpha: 0.85),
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

// ─────────────────────────────────────────────────────────────────────────────
// _SignUpFooter — "Don't have an account? Create one now"
// ─────────────────────────────────────────────────────────────────────────────

class _SignUpFooter extends StatelessWidget {
  const _SignUpFooter();

  @override
  Widget build(BuildContext context) {
    // Using Row + GestureDetector instead of RichText + TapGestureRecognizer
    // to avoid the StatelessWidget memory-leak pattern (recognizer never disposed).
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "Don't have an account?",
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textSecondaryDark,
          ),
        ),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: () {
            // TODO: Navigate to registration screen.
          },
          child: Text(
            'Create one now',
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
