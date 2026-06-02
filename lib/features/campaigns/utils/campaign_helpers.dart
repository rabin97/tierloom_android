import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import 'campaign_colors.dart';

/// Font fallback stack applied to all campaign typography.
const campaignFontFallback = [
  'Avenir Next',
  'Avenir',
  'Inter',
  'Roboto',
  'sans-serif',
];

/// Converts an API/network error into a user-facing string.
String campaignErrorMessage(Object error) {
  final message = error.toString().trim();
  if (message.isEmpty) return 'We could not load campaigns right now.';
  if (message.startsWith('ApiException: ')) {
    return message.substring('ApiException: '.length);
  }
  return message;
}

/// Extracts up to 2 uppercase initials from a display [name].
String campaignInitials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty);
  final result = parts.take(2).map((part) => part[0].toUpperCase()).join();
  return result.isEmpty ? 'TL' : result;
}

/// Formats a [DateTime] as "Mon DD, YYYY", or returns [fallback].
String formatDate(DateTime? date, String fallback) {
  if (date == null) return fallback;
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}

/// Formats a [DateTime] as "Mon DD, YYYY H:MM AM/PM", or returns "-".
String formatDateTime(DateTime? date) {
  if (date == null) return '-';
  final hour = date.hour == 0
      ? 12
      : (date.hour > 12 ? date.hour - 12 : date.hour);
  final minute = date.minute.toString().padLeft(2, '0');
  final suffix = date.hour >= 12 ? 'PM' : 'AM';
  return '${formatDate(date, '-')} $hour:$minute $suffix';
}

/// [TextStyle] applied to all campaign form field input text.
TextStyle campaignInputTextStyle(CampaignColors colors) =>
    AppTextStyles.bodyMedium.copyWith(
      color: colors.textPrimary,
      letterSpacing: 0,
      fontFamilyFallback: campaignFontFallback,
    );

/// [InputDecoration] applied to all campaign form fields.
InputDecoration campaignInputDecoration(
  CampaignColors colors, {
  required String labelText,
  String? hintText,
  bool alignLabelWithHint = false,
}) {
  return InputDecoration(
    labelText: labelText,
    hintText: hintText,
    alignLabelWithHint: alignLabelWithHint,
    labelStyle: AppTextStyles.bodyMedium.copyWith(
      color: colors.textMuted,
      letterSpacing: 0,
      fontFamilyFallback: campaignFontFallback,
    ),
    hintStyle: AppTextStyles.bodyMedium.copyWith(
      color: colors.textMuted,
      letterSpacing: 0,
      fontFamilyFallback: campaignFontFallback,
    ),
  );
}
