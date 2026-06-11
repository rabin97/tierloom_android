import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../../core/analytics/app_analytics.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/data/auth_api_service.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import '../../settings/data/settings_models.dart';
import '../data/premium_payment_models.dart';
import '../data/premium_payment_service.dart';

enum PremiumCheckoutPhase {
  /// Nothing in flight.
  idle,

  /// Creating the Razorpay subscription on the backend.
  creatingOrder,

  /// Razorpay checkout is open and waiting for the user.
  awaitingPayment,

  /// Payment authorised — confirming the signature with the backend.
  verifying,

  /// Premium membership is active.
  success,

  /// Flow ended without an active membership (see [failure]).
  failed,
}

enum PremiumCheckoutFailure {
  /// User closed the Razorpay checkout.
  cancelled,

  /// Connectivity problem (device or checkout network error).
  network,

  /// Backend rejected the checkout initiation (invalid/expired plan, etc.).
  order,

  /// Razorpay reported the payment as failed.
  payment,

  /// Payment went through but backend confirmation failed.
  verification,
}

/// Orchestrates the backend-driven Razorpay **subscription** flow:
///
///   1. `POST subscription/checkout`         → create Razorpay Subscription
///   2. Open Razorpay Checkout with `subscription_id`
///   3. `POST subscription/checkout/confirm` → verify HMAC-SHA256 signature
///   4. Refresh session (tier activates via webhook — already applied server-side)
class PremiumCheckoutController extends ChangeNotifier {
  PremiumCheckoutController({
    PremiumPaymentRepository? repository,
    AuthApiService? authApi,
  }) : _repository = repository ?? PremiumPaymentApiService(),
       _ownsRepository = repository == null,
       _authApi = authApi ?? AuthApiService(),
       _ownsAuthApi = authApi == null;

  final PremiumPaymentRepository _repository;
  final bool _ownsRepository;
  final AuthApiService _authApi;
  final bool _ownsAuthApi;

  Razorpay? _razorpay;
  bool _disposed = false;

  PremiumCheckoutPhase _phase = PremiumCheckoutPhase.idle;
  PremiumCheckoutFailure? _failure;
  String? _errorMessage;

  /// The active checkout session returned by `POST subscription/checkout`.
  PremiumCheckout? _checkout;
  SettingsPlan? _plan;
  PaymentSuccessResponse? _pendingPayment;

  PremiumCheckoutPhase get phase => _phase;
  PremiumCheckoutFailure? get failure => _failure;
  String? get errorMessage => _errorMessage;

  /// Payment id of the last captured payment (for support messages).
  String? get lastPaymentId => _pendingPayment?.paymentId;

  /// True while any step is in flight — used to block duplicate requests.
  bool get isBusy =>
      _phase == PremiumCheckoutPhase.creatingOrder ||
      _phase == PremiumCheckoutPhase.awaitingPayment ||
      _phase == PremiumCheckoutPhase.verifying;

  /// True when a captured payment failed confirmation and can be retried.
  bool get canRetryVerification =>
      _phase == PremiumCheckoutPhase.failed &&
      _failure == PremiumCheckoutFailure.verification &&
      _pendingPayment != null;

  /// Starts the payment flow for [plan]. Ignored while a flow is in flight.
  Future<void> startCheckout(SettingsPlan plan) async {
    if (isBusy) return; // Prevent duplicate payment requests.

    _plan = plan;
    _pendingPayment = null;
    appAnalytics.track(PremiumEvents.paymentInitiated, {
      'tier': plan.tier,
      'audience': plan.audience,
      'priceInr': plan.priceInr,
    });

    _setPhase(PremiumCheckoutPhase.creatingOrder);
    final PremiumCheckout checkout;
    try {
      checkout = await _repository.initiateCheckout(planTier: plan.tier);
    } on ApiException catch (error, stackTrace) {
      appAnalytics.error(
        'Premium checkout initiation failed',
        cause: error,
        stackTrace: stackTrace,
      );
      _fail(
        error.statusCode == null
            ? PremiumCheckoutFailure.network
            : PremiumCheckoutFailure.order,
        error.message,
      );
      return;
    } catch (error, stackTrace) {
      appAnalytics.error(
        'Premium checkout initiation failed',
        cause: error,
        stackTrace: stackTrace,
      );
      _fail(
        PremiumCheckoutFailure.order,
        'The payment session could not be prepared. Please try again.',
      );
      return;
    }

    if (_disposed) return;
    _checkout = checkout;
    _openCheckout(checkout);
  }

  /// Re-sends a captured payment to the backend confirmation API.
  Future<void> retryVerification() async {
    final payment = _pendingPayment;
    if (payment == null || isBusy) return;
    await _confirmAndActivate(payment);
  }

  /// Resets a failed/successful flow back to idle.
  void reset() {
    if (isBusy) return;
    _phase = PremiumCheckoutPhase.idle;
    _failure = null;
    _errorMessage = null;
    _checkout = null;
    _pendingPayment = null;
    notifyListeners();
  }

  void _openCheckout(PremiumCheckout checkout) {
    var launchErrorHandled = false;

    void handleLaunchError(Object error, StackTrace stackTrace) {
      if (launchErrorHandled || _disposed) return;
      launchErrorHandled = true;
      appAnalytics.error(
        'Razorpay checkout failed to open',
        cause: error,
        stackTrace: stackTrace,
      );
      _fail(
        PremiumCheckoutFailure.payment,
        error is MissingPluginException
            ? 'Payments are unavailable in this app build. Please close the '
                  'app, install the latest build, and try again.'
            : 'The payment screen could not be opened. Please try again.',
      );
    }

    runZonedGuarded(() {
      final razorpay = _razorpay ??= _createRazorpay();
      final AuthUser? user = authSessionStore.user;

      // Razorpay subscription checkout options.
      // Key difference from order flow: use `subscription_id`, NOT `order_id`.
      // Do NOT pass `amount` — Razorpay derives the charge amount from the plan.
      final options = <String, dynamic>{
        'key': checkout.keyId,
        'subscription_id': checkout.subscriptionId,
        'currency': checkout.currency,
        'name': checkout.merchantName ?? 'Tierloom',
        'description':
            checkout.description ??
            '${checkout.planLabel ?? _plan?.label ?? 'Premium'} membership',
        'prefill': {
          if (user != null) 'email': user.email,
          if (user != null) 'name': user.displayName,
        },
        'theme': {'color': '#0FA3C1'},
        'retry': {'enabled': true, 'max_count': 1},
        // Auto-dismiss checkout after 10 minutes to avoid stale sessions.
        'timeout': 600,
      };

      _setPhase(PremiumCheckoutPhase.awaitingPayment);
      appAnalytics.track(PremiumEvents.checkoutOpened, {
        'subscriptionId': checkout.subscriptionId,
      });
      try {
        razorpay.open(options);
      } catch (error, stackTrace) {
        handleLaunchError(error, stackTrace);
      }
    }, handleLaunchError);
  }

  Razorpay _createRazorpay() {
    final razorpay = Razorpay();
    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
    return razorpay;
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    // For subscription checkout, the Razorpay Flutter SDK returns:
    //   response.paymentId   = razorpay_payment_id  (pay_xxx)
    //   response.orderId     = razorpay_subscription_id (sub_xxx)
    //   response.signature   = HMAC-SHA256(paymentId + "|" + subscriptionId)
    appAnalytics.track(PremiumEvents.paymentSuccess, {
      'paymentId': response.paymentId,
      'subscriptionId':
          response.orderId, // orderId holds subscription_id in sub flow
    });
    unawaited(_confirmAndActivate(response));
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    if (response.code == Razorpay.PAYMENT_CANCELLED) {
      appAnalytics.track(PremiumEvents.paymentCancelled);
      _fail(
        PremiumCheckoutFailure.cancelled,
        'Payment cancelled. You have not been charged.',
      );
      return;
    }

    appAnalytics.track(PremiumEvents.paymentFailed, {
      'code': response.code,
      'message': response.message,
    });

    if (response.code == Razorpay.NETWORK_ERROR) {
      _fail(
        PremiumCheckoutFailure.network,
        'The payment could not be completed because of a network problem. '
        'Check your connection and try again.',
      );
      return;
    }

    _fail(
      PremiumCheckoutFailure.payment,
      'The payment did not go through. You have not been charged — '
      'please try again or use a different payment method.',
    );
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    appAnalytics.track(PremiumEvents.externalWallet, {
      'wallet': response.walletName,
    });
  }

  Future<void> _confirmAndActivate(PaymentSuccessResponse payment) async {
    _pendingPayment = payment;

    // For Razorpay subscription checkout, `payment.orderId` carries the
    // subscription ID (sub_xxx). Fall back to the locally stored checkout ID.
    final subscriptionId = payment.orderId ?? _checkout?.subscriptionId;
    final paymentId = payment.paymentId;
    final signature = payment.signature;

    if (subscriptionId == null || paymentId == null || signature == null) {
      _fail(
        PremiumCheckoutFailure.verification,
        'The payment response was incomplete. If money was deducted it '
        'will be refunded automatically. Please contact support.',
      );
      return;
    }

    _setPhase(PremiumCheckoutPhase.verifying);
    try {
      await _repository.confirmCheckout(
        subscriptionId: subscriptionId,
        paymentId: paymentId,
        signature: signature,
      );
    } on ApiException catch (error, stackTrace) {
      appAnalytics.error(
        'Premium payment confirmation failed',
        cause: error,
        stackTrace: stackTrace,
      );
      appAnalytics.track(PremiumEvents.verificationFailed, {
        'paymentId': paymentId,
      });
      _fail(
        PremiumCheckoutFailure.verification,
        'Your payment was received but could not be confirmed yet. '
        'Tap retry, or contact support quoting payment id $paymentId.',
      );
      return;
    } catch (error, stackTrace) {
      appAnalytics.error(
        'Premium payment confirmation failed',
        cause: error,
        stackTrace: stackTrace,
      );
      _fail(
        PremiumCheckoutFailure.verification,
        'Your payment was received but could not be confirmed yet. '
        'Tap retry, or contact support quoting payment id $paymentId.',
      );
      return;
    }

    await _refreshSession();
    if (_disposed) return;

    appAnalytics.track(PremiumEvents.premiumActivated, {
      'paymentId': paymentId,
    });
    _failure = null;
    _errorMessage = null;
    _setPhase(PremiumCheckoutPhase.success);
  }

  /// Re-fetches the current user so `subscriptionTier` is PREMIUM everywhere
  /// (profile, settings, premium-gated features) and persists the refreshed
  /// session to secure storage so Premium survives app restarts.
  ///
  /// Note: the actual tier upgrade fires via the Razorpay webhook
  /// (`subscription.activated`). This refresh ensures the local session
  /// reflects the server state after the webhook has been processed.
  Future<void> _refreshSession() async {
    final session = authSessionStore.session;
    if (session == null) return;
    try {
      final user = await _authApi.fetchCurrentUser(session.accessToken);
      authSessionStore.setSession(
        AuthSession(
          accessToken: session.accessToken,
          refreshToken: session.refreshToken,
          user: user,
        ),
      );
    } catch (error, stackTrace) {
      // Membership is already active server-side; the next session restore
      // will sync it. Don't fail the success flow over this.
      appAnalytics.error(
        'Failed to refresh user after premium activation',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  void _fail(PremiumCheckoutFailure failure, String message) {
    _failure = failure;
    _errorMessage = message;
    _setPhase(PremiumCheckoutPhase.failed);
  }

  void _setPhase(PremiumCheckoutPhase phase) {
    if (_disposed) return;
    _phase = phase;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _razorpay?.clear();
    if (_ownsRepository) _repository.close();
    if (_ownsAuthApi) _authApi.close();
    super.dispose();
  }
}
