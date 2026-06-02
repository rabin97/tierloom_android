import 'package:flutter/foundation.dart';

import 'auth_models.dart';

final authSessionStore = AuthSessionStore();

class AuthSessionStore extends ChangeNotifier {
  AuthSession? _session;

  AuthSession? get session => _session;
  AuthUser? get user => _session?.user;
  String? get accessToken => _session?.accessToken;
  bool get isSignedIn => _session != null;

  void setSession(AuthSession session) {
    _session = session;
    notifyListeners();
  }

  void clear() {
    _session = null;
    notifyListeners();
  }
}
