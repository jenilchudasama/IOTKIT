import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iot_kit/core/theme/app_theme.dart';
import 'package:iot_kit/features/splash/splash_screen.dart';
import 'package:iot_kit/shared/widgets/chip_loader.dart';

void main() {
  testWidgets('splash shows every letter of the name once its animation ends', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: const SplashScreen()));
    await tester.pump(const Duration(seconds: 3));
    for (final letter in ['I', 'O', 'T', 'K', 'I', 'T']) {
      expect(find.text(letter), findsWidgets); // "I" and "T" appear twice
    }
    expect(find.byType(ChipLoader), findsOneWidget);
  });
}
