import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iot_kit/core/glass/glass_panel.dart';
import 'package:iot_kit/core/performance/device_tier.dart';
import 'package:iot_kit/core/theme/app_theme.dart';

Widget _host({required bool effects, required Widget child}) => ProviderScope(
      overrides: [effectsEnabledProvider.overrideWithValue(effects)],
      child: MaterialApp(theme: AppTheme.light(), home: Scaffold(body: child)),
    );

void main() {
  testWidgets('GlassPanel uses blur on capable phones', (tester) async {
    await tester.pumpWidget(_host(effects: true, child: const GlassPanel(child: Text('Cart'))));
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.text('Cart'), findsOneWidget);
  });

  testWidgets('GlassPanel falls back to a solid surface on low-end phones', (tester) async {
    await tester.pumpWidget(_host(effects: false, child: const GlassPanel(child: Text('Cart'))));
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.text('Cart'), findsOneWidget);
  });
}
