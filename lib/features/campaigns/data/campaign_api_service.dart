import 'dart:async';
import 'dart:io';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/data/authenticated_api_client.dart';
import '../../auth/data/auth_session_store.dart';
import 'campaign_models.dart';

abstract class CampaignRepository {
  Future<CampaignPage> searchCampaigns({
    required CampaignMode mode,
    int page = 1,
    int limit = 20,
  });

  Future<CampaignRecord> fetchCampaign(String id);

  Future<CampaignApplication> pitchCampaign({
    required String campaignId,
    required CampaignPitch pitch,
  });

  void close();
}

class CampaignApiService implements CampaignRepository {
  CampaignApiService({ApiClient? client})
    : _client = client ?? authenticatedApiClient();

  final ApiClient _client;

  @override
  void close() => _client.close();

  @override
  Future<CampaignPage> searchCampaigns({
    required CampaignMode mode,
    int page = 1,
    int limit = 20,
  }) async {
    final response = await _authorizedRequest(
      () => _client.getJson(
        'search/campaigns',
        queryParameters: {
          'page': '$page',
          'limit': '$limit',
          'applicationState': mode.apiValue,
          if (mode != CampaignMode.applied) 'status': 'OPEN',
        },
        bearerToken: _accessToken,
      ),
    );
    return CampaignPage.fromJson(response);
  }

  @override
  Future<CampaignRecord> fetchCampaign(String id) async {
    final response = await _authorizedRequest(
      () => _client.getJson('campaigns/$id', bearerToken: _accessToken),
    );
    final campaign = CampaignRecord.fromJson(response);
    if (campaign == null) {
      throw const ApiException('The campaign response could not be read.');
    }
    return campaign;
  }

  @override
  Future<CampaignApplication> pitchCampaign({
    required String campaignId,
    required CampaignPitch pitch,
  }) async {
    final response = await _authorizedRequest(
      () => _client.postJson(
        'campaigns/$campaignId/applications',
        body: pitch.toJson(),
        bearerToken: _accessToken,
      ),
    );
    return CampaignApplication.fromJson(response);
  }

  String get _accessToken {
    final token = authSessionStore.accessToken;
    if (token == null || token.isEmpty) {
      throw const ApiException('Please sign in to load campaigns.');
    }
    return token;
  }

  Future<Map<String, dynamic>> _authorizedRequest(
    Future<Map<String, dynamic>> Function() request,
  ) async {
    try {
      return await request();
    } on ApiException {
      rethrow;
    } on FormatException {
      throw const ApiException('The campaign response could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }
}
