import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/logging/log.dart';

/// Holds the sign-in state and role for the router. It notifies the router on
/// every change, so redirects run again without rebuilding screens.
class SessionController extends ChangeNotifier {
  SessionController(this._client) {
    _sub = _client.auth.onAuthStateChange.listen((_) => _load());
    _load();
  }

  final SupabaseClient _client;
  StreamSubscription<AuthState>? _sub;

  bool _loading = true;
  String? _role;

  bool get isLoading => _loading;
  bool get isSignedIn => _client.auth.currentSession != null;
  bool get isAdmin => _role == 'admin';

  Future<void> _load() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) {
      _role = null;
      _loading = false;
      notifyListeners();
      return;
    }
    _loading = true;
    notifyListeners();
    try {
      final row = await _client.from('profiles').select('role').eq('id', uid).maybeSingle();
      _role = row?['role'] as String?;
    } catch (e, s) {
      logError('load role', e, s);
      _role = null;
    }
    _loading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
