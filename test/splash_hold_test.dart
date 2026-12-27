import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:iot_kit/app/session.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final _server = MockClient((request) async {
  final body = request.url.path.contains('/auth/')
      ? {
          'access_token': 'token',
          'token_type': 'bearer',
          'expires_in': 3600,
          'refresh_token': 'refresh',
          'user': {'id': 'u1', 'aud': 'authenticated', 'app_metadata': {}, 'user_metadata': {}, 'created_at': '2026-01-01'},
        }
      : [
          {'role': 'customer'}
        ];
  return Response(jsonEncode(body), 200, headers: {'content-type': 'application/json'}, request: request);
});

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

void main() {
  test('splash is held on app start and again after sign in, not on refresh', () async {
    final client = SupabaseClient(
      'http://localhost:1',
      'anon',
      httpClient: _server,
      authOptions: const AuthClientOptions(autoRefreshToken: false, authFlowType: AuthFlowType.implicit),
    );
    final session = SessionController(client);

    await _wait(4000);
    expect(session.isLoading, isTrue);
    await _wait(1000);
    expect(session.isLoading, isFalse);

    await client.auth.signInWithPassword(email: 'a@b.co', password: 'password1');
    await _wait(2500);
    expect(session.isLoading, isTrue);
    await _wait(1000);
    expect(session.isLoading, isFalse);

    await client.auth.refreshSession();
    await _wait(100);
    expect(session.isLoading, isFalse);

    session.dispose();
  });
}
