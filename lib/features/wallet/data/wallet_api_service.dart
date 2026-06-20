import 'dart:async';
import 'dart:io';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/data/authenticated_api_client.dart';
import '../../auth/data/auth_session_store.dart';
import 'wallet_models.dart';

abstract class WalletRepository {
  Future<WalletRecord> fetchWallet();

  Future<List<WithdrawalRecord>> fetchWithdrawals();

  Future<WithdrawalRecord> fetchWithdrawal(String id);

  Future<WithdrawalRecord> initiateWithdrawal(WithdrawalRequest request);

  void close();
}

class WalletApiService implements WalletRepository {
  WalletApiService({ApiClient? client})
    : _client = client ?? authenticatedApiClient();

  final ApiClient _client;

  @override
  void close() => _client.close();

  @override
  Future<WalletRecord> fetchWallet() async {
    final response = await _authorizedRequest(
      () => _client.getJson('wallet', bearerToken: _accessToken),
    );
    return WalletRecord.fromJson(response);
  }

  @override
  Future<List<WithdrawalRecord>> fetchWithdrawals() async {
    final response = await _authorizedRequest(
      () =>
          _client.getJsonValue('wallet/withdrawals', bearerToken: _accessToken),
    );
    final items = _itemsFrom(response);
    return items
        .map(WithdrawalRecord.fromJson)
        .whereType<WithdrawalRecord>()
        .toList(growable: false);
  }

  @override
  Future<WithdrawalRecord> fetchWithdrawal(String id) async {
    final response = await _authorizedRequest(
      () => _client.getJson(
        'wallet/withdrawals/${Uri.encodeComponent(id)}',
        bearerToken: _accessToken,
      ),
    );
    final withdrawal = WithdrawalRecord.fromJson(response);
    if (withdrawal == null) {
      throw const ApiException('The withdrawal response could not be read.');
    }
    return withdrawal;
  }

  @override
  Future<WithdrawalRecord> initiateWithdrawal(WithdrawalRequest request) async {
    final response = await _authorizedRequest(
      () => _client.postJson(
        'wallet/withdraw',
        body: request.toJson(),
        bearerToken: _accessToken,
      ),
    );
    final withdrawal = WithdrawalRecord.fromJson(response);
    if (withdrawal == null) {
      throw const ApiException('The withdrawal response could not be read.');
    }
    return withdrawal;
  }

  String get _accessToken {
    final token = authSessionStore.accessToken;
    if (token == null || token.isEmpty) {
      throw const ApiException('Please sign in to load your wallet.');
    }
    return token;
  }

  Future<T> _authorizedRequest<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on ApiException {
      rethrow;
    } on FormatException {
      throw const ApiException('The wallet response could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }
}

List<Object?> _itemsFrom(Object? value) {
  if (value is List) return value;
  final record = _record(value);
  if (record == null) return const [];

  final data = record['data'];
  if (data is List) return data;
  final dataRecord = _record(data);
  if (dataRecord != null) {
    final nested = dataRecord['data'];
    if (nested is List) return nested;
    final items = dataRecord['items'];
    if (items is List) return items;
  }

  final items = record['items'];
  return items is List ? items : const [];
}

Map<String, Object?>? _record(Object? value) {
  if (value is Map<String, Object?>) return value;
  if (value is Map) return value.map((key, value) => MapEntry('$key', value));
  return null;
}
