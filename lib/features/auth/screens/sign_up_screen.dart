import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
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
import '../widgets/signup_role_card.dart';
import '../widgets/terms_acceptance.dart';

enum SignupRole { creator, brand }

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

  SignupRole? _selectedRole;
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

  void _selectRole(SignupRole role) {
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
      return AuthScaffold(
        card: AuthCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AuthCardHeader(
                title: 'Start your Tierloom workspace',
                subtitle:
                    'Choose how you want to work before creating your account.',
              ),
              const SizedBox(height: AppSpacing.lg),
              SignupRoleCard(
                title: 'Join as a Creator',
                description:
                    'Showcase your portfolio, verify audience metrics, manage campaign deliverables, and access payouts.',
                action: 'Create Creator Account',
                icon: Icons.star_outline_rounded,
                onTap: () => _selectRole(SignupRole.creator),
              ),
              const SizedBox(height: AppSpacing.md),
              SignupRoleCard(
                title: 'Join as a Brand',
                description:
                    'Create team workspaces, build briefs, post campaign opportunities, review work, and settle payments.',
                action: 'Create Brand Account',
                icon: Icons.business_outlined,
                onTap: () => _selectRole(SignupRole.brand),
              ),
            ],
          ),
        ),
        footer: AuthFooter(
          prompt: 'Already have an account?',
          action: 'Sign in',
          onTap: () => goBackToSignIn(context),
        ),
      );
    }

    final isBrand = role == SignupRole.brand;

    return AuthScaffold(
      card: AuthCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthCardHeader(
              title: 'Register as a ${isBrand ? 'Brand' : 'Creator'}',
              subtitle: 'Enter your details to create your workspace.',
              trailing: TextButton(
                onPressed: _isLoading ? null : _clearRole,
                style: authTextButtonStyle,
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
              AuthBanner.error(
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
                    const AuthFormLabel(label: 'Company name'),
                    const SizedBox(height: AppSpacing.sm),
                    TextFormField(
                      controller: _companyNameCtrl,
                      focusNode: _companyNameFocus,
                      keyboardType: TextInputType.name,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.organizationName],
                      enabled: !_isLoading,
                      validator: AuthValidators.companyName,
                      onFieldSubmitted: (_) =>
                          FocusScope.of(context).requestFocus(_emailFocus),
                      style: fieldTextStyle(context),
                      decoration: authInputDecoration(
                        context,
                        hint: 'e.g. Acme Corp',
                        prefixIcon: Icons.business_outlined,
                      ),
                    ),
                  ] else ...[
                    const AuthFormLabel(label: 'First name'),
                    const SizedBox(height: AppSpacing.sm),
                    TextFormField(
                      controller: _firstNameCtrl,
                      keyboardType: TextInputType.name,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.givenName],
                      enabled: !_isLoading,
                      validator: AuthValidators.firstName,
                      onFieldSubmitted: (_) =>
                          FocusScope.of(context).requestFocus(_lastNameFocus),
                      style: fieldTextStyle(context),
                      decoration: authInputDecoration(
                        context,
                        hint: 'e.g. John',
                        prefixIcon: Icons.person_outline_rounded,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const AuthFormLabel(label: 'Last name'),
                    const SizedBox(height: AppSpacing.sm),
                    TextFormField(
                      controller: _lastNameCtrl,
                      focusNode: _lastNameFocus,
                      keyboardType: TextInputType.name,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.familyName],
                      enabled: !_isLoading,
                      validator: AuthValidators.lastName,
                      onFieldSubmitted: (_) =>
                          FocusScope.of(context).requestFocus(_emailFocus),
                      style: fieldTextStyle(context),
                      decoration: authInputDecoration(
                        context,
                        hint: 'e.g. Doe',
                        prefixIcon: Icons.badge_outlined,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  const AuthFormLabel(label: 'Email'),
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: _emailCtrl,
                    focusNode: _emailFocus,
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
                      hint: 'you@example.com',
                      prefixIcon: Icons.mail_outline_rounded,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const AuthFormLabel(label: 'Username'),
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
                    validator: AuthValidators.username,
                    onFieldSubmitted: (_) =>
                        FocusScope.of(context).requestFocus(_passwordFocus),
                    style: fieldTextStyle(context),
                    decoration: authInputDecoration(
                      context,
                      hint: isBrand ? 'e.g. acmecorp' : 'e.g. johndoe',
                      prefixIcon: Icons.alternate_email_rounded,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const AuthFormLabel(label: 'Password'),
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: _passwordCtrl,
                    focusNode: _passwordFocus,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.newPassword],
                    enabled: !_isLoading,
                    validator: AuthValidators.password,
                    onFieldSubmitted: (_) =>
                        FocusScope.of(context).requestFocus(_confirmPasswordFocus),
                    style: fieldTextStyle(context),
                    decoration: authInputDecoration(
                      context,
                      hint: '••••••••',
                      prefixIcon: Icons.lock_outline_rounded,
                      suffixIcon: PasswordVisibilityButton(
                        obscurePassword: _obscurePassword,
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const AuthFormLabel(label: 'Confirm password'),
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: _confirmPasswordCtrl,
                    focusNode: _confirmPasswordFocus,
                    obscureText: _obscureConfirmPassword,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.newPassword],
                    enabled: !_isLoading,
                    validator: (value) => AuthValidators.confirmPassword(
                      value,
                      _passwordCtrl.text,
                    ),
                    onFieldSubmitted: (_) => _handleCreateAccount(),
                    style: fieldTextStyle(context),
                    decoration: authInputDecoration(
                      context,
                      hint: '••••••••',
                      prefixIcon: Icons.verified_user_outlined,
                      suffixIcon: PasswordVisibilityButton(
                        obscurePassword: _obscureConfirmPassword,
                        onPressed: () => setState(
                          () => _obscureConfirmPassword =
                              !_obscureConfirmPassword,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TermsAcceptance(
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
                  AuthPrimaryButton(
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
      footer: AuthFooter(
        prompt: 'Already have an account?',
        action: 'Sign in',
        onTap: () => goBackToSignIn(context),
      ),
    );
  }
}
