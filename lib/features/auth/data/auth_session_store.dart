import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'auth_models.dart';

final authSessionStore = AuthSessionStore();

class AuthSessionStore extends ChangeNotifier {
  static const _sessionKey = 'tierloom.auth.session.v1';
  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  AuthSession? _session;
  Future<void> _storageQueue = Future<void>.value();

  AuthSession? get session => _session;
  AuthUser? get user => _session?.user;
  String? get accessToken => _session?.accessToken;
  String? get refreshToken => _session?.refreshToken;
  bool get isSignedIn => _session != null;
  String? get accountKey => _accountKeyFor(_session?.user);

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
    final previousAccountKey = accountKey;
    _session = session;
    if (previousAccountKey != null && previousAccountKey != accountKey) {
      _clearImageMemoryCache();
    }
    if (persist) {
      _storageQueue = _storageQueue.then((_) => _persist(session));
      unawaited(_storageQueue);
    }
    notifyListeners();
  }

  Future<void> clear() async {
    final hadSession = _session != null;
    _session = null;
    if (hadSession) _clearImageMemoryCache();
    _storageQueue = _storageQueue.then((_) => _deleteStoredSession());
    notifyListeners();
    await _storageQueue;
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

  void _clearImageMemoryCache() {
    try {
      final imageCache = PaintingBinding.instance.imageCache;
      imageCache.clear();
      imageCache.clearLiveImages();
    } catch (_) {
      // Image cache eviction only applies after Flutter bindings are ready.
    }
  }
}

String? _accountKeyFor(AuthUser? user) {
  if (user == null) return null;
  final profileId =
      user.creatorProfile?.id ??
      user.brandProfile?.id ??
      user.agencyProfile?.id;
  return [
    user.id,
    user.systemRole.value,
    profileId ?? '',
    user.username,
  ].join('|');
}
