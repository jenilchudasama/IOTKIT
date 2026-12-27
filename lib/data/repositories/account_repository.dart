import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/env.dart';

/// Email accounts use a 6-digit code typed into the app, so no link has to
/// open the app. Google sign-in returns through the app's redirect.
class AccountRepository {
  AccountRepository(this._client);

  final SupabaseClient _client;

  Future<void> signInWithGoogle() {
    return _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: Env.authRedirect,
    );
  }

  Future<void> signInWithEmail({required String email, required String password}) {
    return _client.auth.signInWithPassword(email: email.trim(), password: password);
  }

  /// Creates the account and emails a code. The profile row gets name and phone
  /// from the metadata through the handle_new_user trigger.
  Future<void> signUpWithEmail({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) {
    return _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'full_name': name.trim(), 'phone': phone.trim()},
    );
  }

  /// Confirms the sign-up code. On success the user is signed in.
  Future<void> verifySignUpCode({required String email, required String code}) {
    return _client.auth.verifyOTP(type: OtpType.signup, email: email.trim(), token: code.trim());
  }

  Future<void> resendSignUpCode(String email) {
    return _client.auth.resend(type: OtpType.signup, email: email.trim());
  }

  /// Sends a reset code. Confirm it with [verifyRecoveryCode], then set the password.
  Future<void> sendResetCode(String email) {
    return _client.auth.resetPasswordForEmail(email.trim());
  }

  Future<void> verifyRecoveryCode({required String email, required String code}) {
    return _client.auth.verifyOTP(type: OtpType.recovery, email: email.trim(), token: code.trim());
  }

  Future<void> setNewPassword(String password) {
    return _client.auth.updateUser(UserAttributes(password: password));
  }

  /// The address saved at an earlier checkout, or null.
  Future<Map<String, dynamic>?> fetchDefaultAddress() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return null;
    return _client
        .from('addresses')
        .select('full_name, phone, line1, line2, city, state, pin')
        .eq('user_id', uid)
        .eq('is_default', true)
        .maybeSingle();
  }

  /// Keeps one default address per customer. Replaces the earlier one.
  /// shortcut: delete then insert is two calls, not atomic; add a unique index and upsert if this ever races.
  Future<void> saveDefaultAddress(Map<String, dynamic> address) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return;
    await _client.from('addresses').delete().eq('user_id', uid).eq('is_default', true);
    await _client.from('addresses').insert({...address, 'user_id': uid, 'is_default': true});
  }

  Future<void> signOut() => _client.auth.signOut();

  /// Calls the delete-account Edge Function, then clears the local session.
  Future<void> deleteAccount() async {
    await _client.functions.invoke('delete-account');
    await _client.auth.signOut();
  }

  Future<Map<String, dynamic>?> fetchProfile() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return null;
    return _client.from('profiles').select('full_name, email, phone, role').eq('id', uid).maybeSingle();
  }
}
