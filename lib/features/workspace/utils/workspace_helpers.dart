import 'package:flutter/material.dart';

import '../../../core/network/api_exception.dart';
import '../../auth/data/auth_models.dart';

bool isWorkspaceRole(SystemRole? role) =>
    role == SystemRole.brand || role == SystemRole.agency;

String workspaceIdFor(AuthUser? user) =>
    user?.brandProfile?.workspaceId ?? user?.agencyProfile?.workspaceId ?? '';

String workspaceNameFor(AuthUser? user) {
  final brandName = user?.brandProfile?.companyName?.trim();
  if (brandName != null && brandName.isNotEmpty) return brandName;

  final agencyName = user?.agencyProfile?.agencyName?.trim();
  if (agencyName != null && agencyName.isNotEmpty) return agencyName;

  final displayName = user?.displayName.trim() ?? '';
  if (displayName.isNotEmpty) return displayName;

  final username = user?.username.trim() ?? '';
  if (username.isNotEmpty) return username;

  return 'Workspace';
}

String workspaceRoleLabelFor(SystemRole? role) {
  if (role == SystemRole.agency) return 'Agency campaign ops';
  return 'Brand campaign ops';
}

String workspaceInitials(String value) {
  final parts = value
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'TL';
  if (parts.length == 1) {
    final word = parts.first;
    return word.substring(0, word.length >= 2 ? 2 : 1).toUpperCase();
  }
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

String workspaceErrorMessage(Object error) {
  if (error is ApiException) return error.message;
  final message = error.toString().trim();
  if (message.isEmpty) return 'We could not load your workspace right now.';
  return message.replaceFirst(RegExp(r'^Exception:\s*'), '');
}

String formatWorkspaceBudget(num min, num max, String currency) {
  if (min <= 0 && max <= 0) return 'Not set';
  if (max <= 0 || min == max) return _formatMoney(min, currency);
  return '${_formatMoney(min, currency)} - ${_formatMoney(max, currency)}';
}

String formatRelativeWorkspaceTime(DateTime? date) {
  if (date == null) return 'Just now';
  final diff = DateTime.now().difference(date);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  return '${diff.inDays}d ago';
}

String healthScoreLabel(int score) {
  if (score >= 85) return 'Excellent';
  if (score >= 70) return 'Good';
  if (score >= 50) return 'Needs work';
  if (score > 0) return 'Critical';
  return 'Computing';
}

IconData activityIconFor(String event) {
  switch (event) {
    case 'CAMPAIGN_PUBLISHED':
      return Icons.bolt_rounded;
    case 'CREATOR_APPLIED':
      return Icons.group_add_outlined;
    case 'APPLICATION_ACCEPTED':
      return Icons.check_circle_outline_rounded;
    case 'APPLICATION_REJECTED':
      return Icons.cancel_outlined;
    case 'CAMPAIGN_ARCHIVED':
      return Icons.archive_outlined;
    case 'CAMPAIGN_CREATED':
    default:
      return Icons.add_rounded;
  }
}

Color activityColorFor(String event) {
  switch (event) {
    case 'CAMPAIGN_PUBLISHED':
    case 'APPLICATION_ACCEPTED':
      return const Color(0xFF10B981);
    case 'CREATOR_APPLIED':
      return const Color(0xFF8B5CF6);
    case 'APPLICATION_REJECTED':
      return const Color(0xFFE11D48);
    case 'CAMPAIGN_ARCHIVED':
      return const Color(0xFF64748B);
    case 'CAMPAIGN_CREATED':
    default:
      return const Color(0xFF22D3EE);
  }
}

String _currencySymbol(String currency) {
  switch (currency.toUpperCase()) {
    case 'INR':
      return '₹';
    case 'GBP':
      return '£';
    case 'EUR':
      return '€';
    case 'USD':
    default:
      return r'$';
  }
}

String _formatMoney(num value, String currency) {
  final symbol = _currencySymbol(currency);
  final absolute = value.abs();
  final suffix = absolute >= 1000000
      ? 'M'
      : absolute >= 1000
      ? 'K'
      : '';
  final divisor = suffix == 'M'
      ? 1000000
      : suffix == 'K'
      ? 1000
      : 1;
  final compact = value / divisor;
  final hasDecimal =
      compact.abs() < 10 && compact.truncateToDouble() != compact;
  return '$symbol${compact.toStringAsFixed(hasDecimal ? 1 : 0)}$suffix';
}
