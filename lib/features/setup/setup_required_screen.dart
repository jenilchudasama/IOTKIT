import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Shown when env.json still holds placeholders, so the app never crashes on
/// a missing key. It names exactly what to fill in.
class SetupRequiredApp extends StatelessWidget {
  const SetupRequiredApp({super.key, required this.missing});

  final List<String> missing;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Setup required', style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 16),
                const Text('Fill these values in env.json, then run the app again:'),
                const SizedBox(height: 12),
                for (final key in missing)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(key, style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                const SizedBox(height: 24),
                const Text('Run command:'),
                const SizedBox(height: 6),
                const SelectableText('flutter run --dart-define-from-file=env.json'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
