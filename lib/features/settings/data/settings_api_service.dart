import 'dart:async';
import 'dart:io';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/data/authenticated_api_client.dart';
import '../../auth/data/auth_session_store.dart';
import 'settings_models.dart';

abstract class SettingsRepository {
  Future<List<SettingsPlan>> fetchPlans();

  Future<SettingsSubscription> fetchSubscription();

  Future<SettingsBillingHistory> fetchBillingHistory();

  Future<String> fetchInvoiceDownloadUrl(String invoiceId);

  Future<SettingsSubscription> cancelSubscription();

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  Future<void> closeAccount();

  void close();
}

class SettingsApiService implements SettingsRepository {
  SettingsApiService({ApiClient? client})
    : _client = client ?? authenticatedApiClient();

  final ApiClient _client;

  @override
  void close() => _client.close();

  @override
  Future<List<SettingsPlan>> fetchPlans() async {
    final response = await _request(
      () => _client.getJson('subscription/plans'),
    );
    final payload = _unwrap(response);
    final plans = payload['plans'];
    if (plans is! List) return const [];
    return plans
        .whereType<Map>()
        .map((item) => SettingsPlan.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }

  @override
  Future<SettingsSubscription> fetchSubscription() async {
    final response = await _request(
      () => _client.getJson('subscription/me', bearerToken: _accessToken),
    );
    return SettingsSubscription.fromJson(_unwrap(response));
  }

  @override
  Future<SettingsBillingHistory> fetchBillingHistory() async {
    final response = await _request(
      () => _client.getJson(
        'subscription/billing-history',
        bearerToken: _accessToken,
      ),
    );
    return SettingsBillingHistory.fromJson(_unwrap(response));
  }

  @override
  Future<String> fetchInvoiceDownloadUrl(String invoiceId) async {
    final response = await _request(
      () => _client.getJson(
        'subscription/invoice/${Uri.encodeComponent(invoiceId)}/download',
        bearerToken: _accessToken,
      ),
    );
    final url = _unwrap(response)['url'];
    if (url is String && url.trim().isNotEmpty) return url.trim();
    throw const ApiException('Invoice download is not available yet.');
  }

  @override
  Future<SettingsSubscription> cancelSubscription() async {
    final response = await _request(
      () => _client.postJson(
        'subscription/cancel',
        body: const {},
        bearerToken: _accessToken,
      ),
    );
    return SettingsSubscription.fromJson(_unwrap(response));
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _request(
      () => _client.patchJson(
        'auth/password',
        body: {'currentPassword': currentPassword, 'newPassword': newPassword},
        bearerToken: _accessToken,
      ),
    );
  }

  @override
  Future<void> closeAccount() async {
    await _request(
      () => _client.deleteJson('user/me', bearerToken: _accessToken),
    );
  }

  String get _accessToken {
    final token = authSessionStore.accessToken;
    if (token == null || token.isEmpty) {
      throw const ApiException('Please sign in to manage settings.');
    }
    return token;
  }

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
      throw const ApiException('The settings response could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }
}
