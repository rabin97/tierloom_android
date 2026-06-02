import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../utils/auth_colors.dart';

class SecondaryActionText extends StatelessWidget {
  final String label;

  const SecondaryActionText(this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AuthColors.of(context);

    return Text(
      label,
      style: AppTextStyles.bodySmall.copyWith(
        color: colors.textSecondary,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}
