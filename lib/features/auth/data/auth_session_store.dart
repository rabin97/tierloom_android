import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'auth_models.dart';

final authSessionStore = AuthSessionStore();

class AuthSessionStore extends ChangeNotifier {
  static const _sessionKey = 'tierloom.auth.session.v1';
  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  AuthSession? _session;

  AuthSession? get session => _session;
  AuthUser? get user => _session?.user;
  String? get accessToken => _session?.accessToken;
  String? get refreshToken => _session?.refreshToken;
  bool get isSignedIn => _session != null;

  Future<AuthSession?> readStoredSession() async {
    try {
      final raw = await _storage.read(key: _sessionKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return AuthSession.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  void setSession(AuthSession session, {bool persist = true}) {
    _session = session;
    if (persist) unawaited(_persist(session));
    notifyListeners();
  }

  void clear() {
    _session = null;
    unawaited(_deleteStoredSession());
    notifyListeners();
  }

  Future<void> _persist(AuthSession session) async {
    try {
      await _storage.write(key: _sessionKey, value: jsonEncode(session));
    } catch (_) {
      // Secure storage is unavailable in some test/runtime contexts.
    }
  }

  Future<void> _deleteStoredSession() async {
    try {
      await _storage.delete(key: _sessionKey);
    } catch (_) {
      // Secure storage is unavailable in some test/runtime contexts.
    }
  }
}
