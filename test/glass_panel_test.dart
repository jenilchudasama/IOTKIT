import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iot_kit/core/glass/glass_panel.dart';
import 'package:iot_kit/core/theme/app_theme.dart';

void main() {
  testWidgets('GlassPanel is a flat solid panel with no blur', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: const Scaffold(body: GlassPanel(child: Text('Cart'))),
    ));
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.text('Cart'), findsOneWidget);
  });
}
