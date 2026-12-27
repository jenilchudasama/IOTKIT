/// Values the owner fills in. Set them in env.json (copy from env.example.json)
/// and run with: flutter run --dart-define-from-file=env.json
///
/// Only PUBLIC values belong here. The Supabase
/// service_role key must never be placed in the app. They are set as Supabase
/// secrets for the Edge Functions (see README.md).
class Env {
  Env._();

  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'REPLACE_WITH_SUPABASE_URL',
  );

  static const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'REPLACE_WITH_SUPABASE_ANON_KEY',
  );

  /// Optional. Leave empty to turn crash reporting off.
  static const sentryDsn = String.fromEnvironment('SENTRY_DSN', defaultValue: '');

  /// Must match the deep link in AndroidManifest.xml and Info.plist, and the
  /// "Redirect URLs" list in Supabase Auth settings.
  static const authRedirect = 'com.iotkit.app://login-callback/';

  static const appName = 'IOT KIT';

  static bool _isPlaceholder(String v) => v.isEmpty || v.startsWith('REPLACE_');

  /// Names of the values that still hold placeholders.
  static List<String> get missingKeys {
    final missing = <String>[];
    if (_isPlaceholder(supabaseUrl) || !supabaseUrl.startsWith('https://')) {
      missing.add('SUPABASE_URL');
    }
    if (_isPlaceholder(supabaseAnonKey)) missing.add('SUPABASE_ANON_KEY');
    return missing;
  }

  static bool get isConfigured => missingKeys.isEmpty;
}
