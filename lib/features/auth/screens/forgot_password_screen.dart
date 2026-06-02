import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../utils/auth_input_helpers.dart';
import '../utils/auth_validators.dart';
import '../widgets/auth_banner.dart';
import '../widgets/auth_card.dart';
import '../widgets/auth_card_header.dart';
import '../widgets/auth_footer.dart';
import '../widgets/auth_form_label.dart';
import '../widgets/auth_primary_button.dart';
import '../widgets/auth_scaffold.dart';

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
    return AuthScaffold(
      card: AuthCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthCardHeader(
              title: 'Forgot password',
              subtitle: 'Enter your email to receive a secure magic link.',
            ),
            if (_serverError != null) ...[
              const SizedBox(height: AppSpacing.md),
              AuthBanner.error(
                title: 'Reset failed',
                message: _serverError!,
              ),
            ],
            if (_sent) ...[
              const SizedBox(height: AppSpacing.md),
              const AuthBanner.success(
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
                  const AuthFormLabel(label: 'Email address'),
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    autocorrect: false,
                    autofillHints: const [AutofillHints.email],
                    enabled: !_isLoading,
                    validator: AuthValidators.email,
                    onFieldSubmitted: (_) => _handleResetPassword(),
                    style: fieldTextStyle(context),
                    decoration: authInputDecoration(
                      context,
                      hint: 'you@company.com',
                      prefixIcon: Icons.mail_outline_rounded,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AuthPrimaryButton(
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
      footer: AuthFooter(
        prompt: '',
        action: 'Back to login',
        onTap: () => goBackToSignIn(context),
      ),
    );
  }
}
