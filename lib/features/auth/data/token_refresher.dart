import 'dart:async';

import '../../../core/network/api_exception.dart';
import 'auth_api_service.dart';
import 'auth_session_store.dart';

final tokenRefresher = TokenRefresher();

class TokenRefresher {
  final _authApi = AuthApiService();

  Future<void>? _inflightRefresh;
  void Function()? onSessionExpired;

  /// Refreshes the access token. Concurrent callers share the same in-flight
  /// request so the server only sees one refresh per expiry event.
  Future<void> refresh() {
    _inflightRefresh ??= _doRefresh().whenComplete(() {
      _inflightRefresh = null;
    });
    return _inflightRefresh!;
  }

  Future<void> _doRefresh() async {
    final session = authSessionStore.session;
    if (session == null) {
      onSessionExpired?.call();
      return;
    }

    try {
      final refreshed = await _authApi.restoreSession(session);
      authSessionStore.setSession(refreshed);
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await authSessionStore.clear();
        onSessionExpired?.call();
      }
      rethrow;
    }
  }
}
