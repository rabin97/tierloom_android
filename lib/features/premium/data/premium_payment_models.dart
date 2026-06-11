import '../../../core/network/api_exception.dart';

/// A Razorpay **subscription** checkout session created by the backend
/// for a Premium upgrade.
///
/// The backend (`POST subscription/checkout`) is the single source of
/// truth: subscriptionId, currency and the Razorpay key id all come from
/// the server — nothing payment-related is hardcoded in the app.
///
/// Razorpay subscription flow (NOT order flow):
///   1. Backend creates a Razorpay Subscription → returns [PremiumCheckout]
///   2. App opens Razorpay Checkout with `subscription_id`
///   3. On success Razorpay SDK returns paymentId + subscriptionId + signature
///   4. App calls `POST subscription/checkout/confirm` for HMAC-SHA256 verification
///   5. Tier activation fires via Razorpay webhook (`subscription.activated`)
class PremiumCheckout {
  const PremiumCheckout({
    required this.subscriptionId,
    required this.keyId,
    required this.currency,
    this.amount,
    this.planLabel,
    this.planCode,
    this.description,
    this.merchantName,
  });

  /// Razorpay subscription id (`sub_...`), passed to checkout as `subscription_id`.
  final String subscriptionId;

  /// Razorpay public key id (safe to log/display).
  final String keyId;

  final String currency;

  /// Monthly subscription amount in major currency units (e.g. 999 for ₹999).
  /// Used for display only — Razorpay derives the charge amount from the plan.
  final int? amount;

  final String? planLabel;
  final String? planCode;
  final String? description;
  final String? merchantName;

  factory PremiumCheckout.fromJson(Map<String, dynamic> json) {
    final subscriptionId = _firstString(json, const [
      'subscriptionId',
      'subscription_id',
      'razorpaySubscriptionId',
    ]);
    final keyId = _firstString(json, const [
      'keyId',
      'key_id',
      'key',
      'razorpayKeyId',
    ]);

    if (subscriptionId == null || keyId == null) {
      throw const ApiException(
        'The payment session could not be prepared. Please try again.',
      );
    }

    return PremiumCheckout(
      subscriptionId: subscriptionId,
      keyId: keyId,
      currency: _firstString(json, const ['currency']) ?? 'INR',
      amount: _int(json['amount']),
      planLabel: _firstString(json, const ['planLabel', 'plan', 'tierLabel']),
      planCode: _firstString(json, const ['planCode', 'code']),
      description: _firstString(json, const ['description', 'message']),
      merchantName: _firstString(json, const ['merchantName', 'name']),
    );
  }
}

String? _firstString(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value is String && value.trim().isNotEmpty) return value.trim();
  }
  return null;
}

int? _int(Object? value) {
  if (value is int) return value;
  if (value is num && value.isFinite) return value.round();
  if (value is String) return int.tryParse(value);
  return null;
}
