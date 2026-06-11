import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// Lightweight analytics + diagnostics logger.
///
/// Events are written to the developer log (visible in `flutter logs` /
/// DevTools). When a third-party analytics SDK is added later, forward the
/// events from [track] and [error] to it — every call site stays unchanged.
final appAnalytics = AppAnalytics();

class AppAnalytics {
  static const _name = 'tierloom.analytics';

  void track(String event, [Map<String, Object?> properties = const {}]) {
    developer.log(
      properties.isEmpty ? event : '$event $properties',
      name: _name,
    );
  }

  void error(
    String message, {
    Object? cause,
    StackTrace? stackTrace,
  }) {
    developer.log(
      message,
      name: _name,
      level: 1000,
      error: cause,
      stackTrace: stackTrace,
    );
    if (kDebugMode && cause != null) {
      debugPrint('[$_name] $message: $cause');
    }
  }
}

/// Premium / payment funnel event names.
abstract final class PremiumEvents {
  static const pageViewed = 'premium_upgrade_page_viewed';
  static const upgradeClicked = 'premium_upgrade_button_clicked';
  static const summaryViewed = 'premium_payment_summary_viewed';
  static const paymentInitiated = 'premium_payment_initiated';
  static const checkoutOpened = 'premium_checkout_opened';
  static const paymentSuccess = 'premium_payment_success';
  static const paymentFailed = 'premium_payment_failed';
  static const paymentCancelled = 'premium_payment_cancelled';
  static const externalWallet = 'premium_external_wallet_selected';
  static const verificationFailed = 'premium_payment_verification_failed';
  static const premiumActivated = 'premium_activated';
}
