class AuthValidators {
  const AuthValidators._();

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
