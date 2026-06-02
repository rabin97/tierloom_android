import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../utils/auth_colors.dart';

class AuthFormLabel extends StatelessWidget {
  final String label;

  const AuthFormLabel({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = AuthColors.of(context);

    return Text(
      label,
      style: AppTextStyles.labelMedium.copyWith(
        color: colors.textSecondary,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}
