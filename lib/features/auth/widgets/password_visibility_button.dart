import 'package:flutter/material.dart';

import '../utils/auth_colors.dart';

class PasswordVisibilityButton extends StatelessWidget {
  final bool obscurePassword;
  final VoidCallback onPressed;

  const PasswordVisibilityButton({
    super.key,
    required this.obscurePassword,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AuthColors.of(context);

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
