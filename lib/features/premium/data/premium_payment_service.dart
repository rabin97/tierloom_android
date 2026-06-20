import 'dart:async';
import 'dart:io';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/data/authenticated_api_client.dart';
import '../../auth/data/auth_session_store.dart';
import 'premium_payment_models.dart';

/// Backend-driven Razorpay **subscription** payment flow for Premium upgrades.
///
/// Endpoints (implemented on the server, matching the Client App reference):
///   * `POST subscription/checkout`         — creates a Razorpay Subscription,
///     returns [PremiumCheckout] with `subscriptionId` + `keyId`.
///   * `POST subscription/checkout/confirm` — verifies the HMAC-SHA256 signature
///     (`paymentId|subscriptionId`) and records the payment.
///     Premium tier activation fires via the Razorpay webhook
///     (`subscription.activated` event) — not on this confirm call directly.
abstract class PremiumPaymentRepository {
  Future<PremiumCheckout> initiateCheckout({required String planTier});

  Future<void> confirmCheckout({
    required String subscriptionId,
    required String paymentId,
    required String signature,
  });

  void close();
}

class PremiumPaymentApiService implements PremiumPaymentRepository {
  PremiumPaymentApiService({ApiClient? client})
    : _client = client ?? authenticatedApiClient();

  final ApiClient _client;

  @override
  void close() => _client.close();

  /// `POST subscription/checkout`
  ///
  /// Body: `{ "tier": "PREMIUM" }`
  ///
  /// Response (wrapped in `GlobalResponse.created`):
  /// ```json
  /// {
  ///   "data": {
  ///     "keyId": "rzp_test_...",
  ///     "subscriptionId": "sub_...",
  ///     "targetTier": "PREMIUM",
  ///     "amount": 999,
  ///     "currency": "INR",
  ///     "planCode": "creator-early-bird",
  ///     "planLabel": "Creator Premium Early Bird",
  ///     "message": "..."
  ///   }
  /// }
  /// ```
  @override
  Future<PremiumCheckout> initiateCheckout({required String planTier}) async {
    final response = await _request(
      () => _client.postJson(
        'subscription/checkout',
        body: {'tier': planTier},
        bearerToken: _accessToken,
      ),
    );
    return PremiumCheckout.fromJson(_unwrap(response));
  }

  /// `POST subscription/checkout/confirm`
  ///
  /// Body:
  /// ```json
  /// {
  ///   "razorpayPaymentId": "pay_...",
  ///   "razorpaySubscriptionId": "sub_...",
  ///   "razorpaySignature": "<hmac-sha256>"
  /// }
  /// ```
  ///
  /// The server verifies HMAC-SHA256(`paymentId|subscriptionId`) and records
  /// the payment. Premium tier activation is handled by the Razorpay webhook.
  @override
  Future<void> confirmCheckout({
    required String subscriptionId,
    required String paymentId,
    required String signature,
  }) async {
    await _request(
      () => _client.postJson(
        'subscription/checkout/confirm',
        body: {
          'razorpayPaymentId': paymentId,
          'razorpaySubscriptionId': subscriptionId,
          'razorpaySignature': signature,
        },
        bearerToken: _accessToken,
      ),
    );
  }

  String get _accessToken {
    final token = authSessionStore.accessToken;
    if (token == null || token.isEmpty) {
      throw const ApiException('Please sign in to upgrade to Premium.');
    }
    return token;
  }

  /// Unwraps the `GlobalResponse` envelope (`{ data: {...} }`).
  Map<String, dynamic> _unwrap(Map<String, dynamic> response) {
    final payload = response['data'];
    if (payload is Map<String, dynamic>) return payload;
    return response;
  }

  Future<Map<String, dynamic>> _request(
    Future<Map<String, dynamic>> Function() request,
  ) async {
    try {
      return await request();
    } on ApiException {
      rethrow;
    } on FormatException {
      throw const ApiException('The payment response could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }
}
