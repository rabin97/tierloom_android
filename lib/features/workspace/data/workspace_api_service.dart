import 'dart:async';
import 'dart:io';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/data/authenticated_api_client.dart';
import '../../auth/data/auth_session_store.dart';
import '../../campaigns/data/campaign_models.dart';
import 'workspace_models.dart';

abstract class WorkspaceRepository {
  Future<WorkspaceOverview> fetchOverview(String workspaceId);

  Future<WorkspaceActivity> fetchActivity(String workspaceId);

  Future<CampaignPerformance> fetchCampaignPerformance(
    String workspaceId, {
    int days = 30,
  });

  Future<List<CampaignRecord>> fetchWorkspaceCampaigns(String workspaceId);

  Future<CampaignRecord> fetchWorkspaceCampaign(String campaignId);

  Future<CampaignRecord> createWorkspaceCampaign(WorkspaceCampaignDraft draft);

  Future<CampaignRecord> publishWorkspaceCampaign(String campaignId);

  Future<List<WorkspaceCampaignApplication>> fetchCampaignApplications(
    String campaignId,
  );

  Future<WorkspacePayouts> fetchWorkspacePayouts({
    String status = 'ALL',
    String? query,
    String? cursor,
    int limit = 50,
  });

  Future<WorkspaceSettings> fetchWorkspaceSettings(String workspaceId);

  Future<WorkspaceSettings> updateWorkspaceSettings({
    required String workspaceId,
    required WorkspaceNotificationPreferences notificationPreferences,
  });

  void close();
}

class WorkspaceApiService implements WorkspaceRepository {
  WorkspaceApiService({ApiClient? client})
    : _client = client ?? authenticatedApiClient();

  final ApiClient _client;

  @override
  void close() => _client.close();

  @override
  Future<WorkspaceOverview> fetchOverview(String workspaceId) async {
    final response = await _authorizedRequest(
      () => _client.getJson(
        'workspace/${Uri.encodeComponent(workspaceId)}/overview',
        bearerToken: _accessToken,
      ),
    );
    return WorkspaceOverview.fromJson(response);
  }

  @override
  Future<WorkspaceActivity> fetchActivity(String workspaceId) async {
    final response = await _authorizedRequest(
      () => _client.getJson(
        'workspace/${Uri.encodeComponent(workspaceId)}/activity',
        bearerToken: _accessToken,
      ),
    );
    return WorkspaceActivity.fromJson(response);
  }

  @override
  Future<CampaignPerformance> fetchCampaignPerformance(
    String workspaceId, {
    int days = 30,
  }) async {
    final response = await _authorizedRequest(
      () => _client.getJson(
        'workspace/${Uri.encodeComponent(workspaceId)}/campaign-performance',
        queryParameters: {'days': '$days'},
        bearerToken: _accessToken,
      ),
    );
    return CampaignPerformance.fromJson(response);
  }

  @override
  Future<List<CampaignRecord>> fetchWorkspaceCampaigns(
    String workspaceId,
  ) async {
    final response = await _authorizedRequest(
      () => _client.getJsonValue(
        'campaigns/workspace/${Uri.encodeComponent(workspaceId)}',
        bearerToken: _accessToken,
      ),
    );

    return _campaignItemsFrom(
      response,
    ).map(CampaignRecord.fromJson).whereType<CampaignRecord>().toList();
  }

  @override
  Future<CampaignRecord> fetchWorkspaceCampaign(String campaignId) async {
    final response = await _authorizedRequest(
      () => _client.getJson(
        'campaigns/${Uri.encodeComponent(campaignId)}',
        bearerToken: _accessToken,
      ),
    );
    final campaign = CampaignRecord.fromJson(response);
    if (campaign == null) {
      throw const ApiException('The campaign response could not be read.');
    }
    return campaign;
  }

  @override
  Future<CampaignRecord> createWorkspaceCampaign(
    WorkspaceCampaignDraft draft,
  ) async {
    final response = await _authorizedRequest(
      () => _client.postJson(
        'campaigns',
        body: draft.toJson(),
        bearerToken: _accessToken,
      ),
    );
    final campaign = CampaignRecord.fromJson(response);
    if (campaign == null) {
      throw const ApiException(
        'The created campaign response could not be read.',
      );
    }
    return campaign;
  }

  @override
  Future<CampaignRecord> publishWorkspaceCampaign(String campaignId) async {
    final response = await _authorizedRequest(
      () => _client.patchJson(
        'campaigns/${Uri.encodeComponent(campaignId)}/publish',
        body: const {},
        bearerToken: _accessToken,
      ),
    );
    final campaign = CampaignRecord.fromJson(response);
    if (campaign == null) {
      throw const ApiException(
        'The published campaign response could not be read.',
      );
    }
    return campaign;
  }

  @override
  Future<List<WorkspaceCampaignApplication>> fetchCampaignApplications(
    String campaignId,
  ) async {
    final response = await _authorizedRequest(
      () => _client.getJsonValue(
        'campaigns/${Uri.encodeComponent(campaignId)}/applications',
        bearerToken: _accessToken,
      ),
    );

    return _campaignItemsFrom(response)
        .map(WorkspaceCampaignApplication.fromJson)
        .whereType<WorkspaceCampaignApplication>()
        .toList();
  }

  @override
  Future<WorkspacePayouts> fetchWorkspacePayouts({
    String status = 'ALL',
    String? query,
    String? cursor,
    int limit = 50,
  }) async {
    final response = await _authorizedRequest(
      () => _client.getJson(
        'wallet/workspace-payouts',
        queryParameters: {
          if (status.isNotEmpty) 'status': status,
          if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
          if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
          'limit': '$limit',
        },
        bearerToken: _accessToken,
      ),
    );
    return WorkspacePayouts.fromJson(response);
  }

  @override
  Future<WorkspaceSettings> fetchWorkspaceSettings(String workspaceId) async {
    final response = await _authorizedRequest(
      () => _client.getJson(
        'workspace/${Uri.encodeComponent(workspaceId)}/settings',
        bearerToken: _accessToken,
      ),
    );
    return WorkspaceSettings.fromJson(response);
  }

  @override
  Future<WorkspaceSettings> updateWorkspaceSettings({
    required String workspaceId,
    required WorkspaceNotificationPreferences notificationPreferences,
  }) async {
    final response = await _authorizedRequest(
      () => _client.patchJson(
        'workspace/${Uri.encodeComponent(workspaceId)}/settings',
        body: {'notificationPreferences': notificationPreferences.toJson()},
        bearerToken: _accessToken,
      ),
    );
    return WorkspaceSettings.fromJson(response);
  }

  String get _accessToken {
    final token = authSessionStore.accessToken;
    if (token == null || token.isEmpty) {
      throw const ApiException('Please sign in to load your workspace.');
    }
    return token;
  }

  Future<T> _authorizedRequest<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on ApiException {
      rethrow;
    } on FormatException {
      throw const ApiException('The workspace response could not be read.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your connection and try again.',
      );
    }
  }
}

List<Object?> _campaignItemsFrom(Object? value) {
  final directList = _list(value);
  if (directList != null) return directList;

  final record = _record(value);
  if (record == null) return const [];

  final data = record['data'];
  final dataList = _list(data);
  if (dataList != null) return dataList;

  final dataRecord = _record(data);
  if (dataRecord != null) {
    return _list(dataRecord['data']) ??
        _list(dataRecord['items']) ??
        _list(dataRecord['campaigns']) ??
        const [];
  }

  return _list(record['items']) ?? _list(record['campaigns']) ?? const [];
}

Map<String, Object?>? _record(Object? value) {
  if (value is Map<String, Object?>) return value;
  if (value is Map) return value.map((key, value) => MapEntry('$key', value));
  return null;
}

List<Object?>? _list(Object? value) => value is List ? value : null;
