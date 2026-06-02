import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../utils/auth_colors.dart';
import 'auth_background.dart';

class AuthScaffold extends StatelessWidget {
  final Widget card;
  final Widget footer;

  const AuthScaffold({super.key, required this.card, required this.footer});

  @override
  Widget build(BuildContext context) {
    final colors = AuthColors.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: colors.systemOverlayStyle,
      child: Scaffold(
        backgroundColor: colors.background,
        body: Stack(
          children: [
            Positioned.fill(child: AuthBackground(colors: colors)),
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

class _LogoHeader extends StatelessWidget {
  const _LogoHeader();

  @override
  Widget build(BuildContext context) {
    final colors = AuthColors.of(context);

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
