import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'core/config/env.dart';
import 'core/notifications/alerts.dart';
import 'features/setup/setup_required_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final hasSentry = Env.sentryDsn.isNotEmpty && !Env.sentryDsn.startsWith('REPLACE_');
  if (hasSentry) {
    await SentryFlutter.init(
      (options) {
        options.dsn = Env.sentryDsn;
        options.tracesSampleRate = 0.1;
      },
      appRunner: _boot,
    );
  } else {
    await _boot();
  }
}

Future<void> _boot() async {
  if (!Env.isConfigured) {
    runApp(SetupRequiredApp(missing: Env.missingKeys));
    return;
  }
  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabaseAnonKey,
    authOptions: const FlutterAuthClientOptions(authFlowType: AuthFlowType.pkce),
  );
  await initNotifications();
  runApp(const ProviderScope(child: IotKitApp()));
}
