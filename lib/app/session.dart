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
    _startHold(splashHold);
  }

  /// How long the splash stays on app start, so the animated name can be read.
  static const splashHold = Duration(milliseconds: 4500);

  /// How long it stays right after someone signs in.
  static const loginHold = Duration(seconds: 3);

  final SupabaseClient _client;
  StreamSubscription<AuthState>? _sub;
  Timer? _hold;

  bool _holding = true;
  bool _loading = true;
  String? _uid;
  String? _role;

  bool get isLoading => _loading || _holding;
  bool get isSignedIn => _client.auth.currentSession != null;
  bool get isAdmin => _role == 'admin';

  void _startHold(Duration time) {
    _holding = true;
    _hold?.cancel();
    _hold = Timer(time, () {
      _holding = false;
      notifyListeners();
    });
  }

  Future<void> _load() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) {
      _uid = null;
      _role = null;
      _loading = false;
      notifyListeners();
      return;
    }
    // Token refreshes and profile updates reload the role quietly, without the splash.
    final newUser = uid != _uid;
    _uid = uid;
    if (newUser) {
      _loading = true;
      // On app start the longer splash hold is already running.
      if (!_holding) _startHold(loginHold);
      notifyListeners();
    }
    try {
      final row = await _client.from('profiles').select('role').eq('id', uid).maybeSingle();
      _role = row?['role'] as String?;
    } catch (e, s) {
      logError('load role', e, s);
      if (newUser) _role = null;
    }
    _loading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _hold?.cancel();
    _sub?.cancel();
    super.dispose();
  }
}
