import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iot_kit/core/glass/glass_panel.dart';
import 'package:iot_kit/core/theme/app_theme.dart';

void main() {
  testWidgets('GlassPanel blurs what is behind it and keeps its child', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: const Scaffold(body: GlassPanel(child: Text('Cart'))),
    ));
    final blur = tester.widget<BackdropFilter>(find.byType(BackdropFilter));
    expect(blur.filter, isA<ImageFilter>());
    expect(find.text('Cart'), findsOneWidget);
  });
}
