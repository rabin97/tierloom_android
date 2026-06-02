import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../data/auth_api_service.dart';
import '../data/auth_session_store.dart';
import '../utils/auth_input_helpers.dart';
import '../utils/auth_validators.dart';
import '../widgets/auth_banner.dart';
import '../widgets/auth_card.dart';
import '../widgets/auth_card_header.dart';
import '../widgets/auth_footer.dart';
import '../widgets/auth_form_label.dart';
import '../widgets/auth_primary_button.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/password_visibility_button.dart';
import '../widgets/secondary_action_text.dart';
import 'forgot_password_screen.dart';
import 'sign_up_screen.dart';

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
        setState(() => _serverError = _loginErrorMessage(error));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _loginErrorMessage(Object error) {
    final message = error.toString().trim();
    if (message.toLowerCase().contains('could not reach') ||
        message.toLowerCase().contains('socket')) {
      return 'We could not connect to Tierloom. Check your internet connection and try again.';
    }
    if (message.toLowerCase().contains('too long')) {
      return 'Tierloom is taking longer than usual to respond. Please try again.';
    }
    if (message.toLowerCase().contains('invalid email') ||
        message.toLowerCase().contains('password')) {
      return 'The email or password does not look right. Please check and try again.';
    }
    if (message.isEmpty) {
      return 'We could not sign you in right now. Please try again.';
    }
    return message;
  }

  void _openSignUp() => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const SignUpScreen()),
      );

  void _openForgotPassword() => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
      );

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      card: AuthCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthCardHeader(
              title: 'Sign in to your account',
              subtitle: 'Enter your credentials to access your workspace.',
            ),
            if (_serverError != null) ...[
              const SizedBox(height: AppSpacing.md),
              AuthBanner.error(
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
                  const AuthFormLabel(label: 'Email address'),
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    autofillHints: const [AutofillHints.email],
                    enabled: !_isLoading,
                    validator: AuthValidators.email,
                    onFieldSubmitted: (_) =>
                        FocusScope.of(context).requestFocus(_passwordFocus),
                    style: fieldTextStyle(context),
                    decoration: authInputDecoration(
                      context,
                      hint: 'you@company.com',
                      prefixIcon: Icons.mail_outline_rounded,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const AuthFormLabel(label: 'Password'),
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: _passwordCtrl,
                    focusNode: _passwordFocus,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    enabled: !_isLoading,
                    validator: AuthValidators.loginPassword,
                    onFieldSubmitted: (_) => _handleSignIn(),
                    style: fieldTextStyle(context),
                    decoration: authInputDecoration(
                      context,
                      hint: 'Enter your password',
                      prefixIcon: Icons.lock_outline_rounded,
                      suffixIcon: PasswordVisibilityButton(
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
                      style: authTextButtonStyle,
                      child: const SecondaryActionText('Forgot password?'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AuthPrimaryButton(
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
      footer: AuthFooter(
        prompt: "Don't have an account?",
        action: 'Create one now',
        onTap: _openSignUp,
      ),
    );
  }
}
