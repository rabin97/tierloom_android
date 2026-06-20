import 'dart:io';

import '../../../core/network/api_client.dart';
import 'auth_session_store.dart';
import 'token_refresher.dart';

/// Returns an [ApiClient] that automatically injects the current bearer token
/// and retries once with a fresh token after a 401 response (logging the user
/// out if the refresh itself fails with 401).
ApiClient authenticatedApiClient({HttpClient? httpClient}) {
  return ApiClient(
    httpClient: httpClient,
    tokenProvider: () => authSessionStore.accessToken,
    onUnauthorized: tokenRefresher.refresh,
  );
}
