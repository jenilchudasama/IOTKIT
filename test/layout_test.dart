import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iot_kit/core/theme/app_theme.dart';
import 'package:iot_kit/features/orders/orders_screen.dart';

// Any RenderFlex overflow fails the test, so these run on the smallest phones.
void main() {
  for (final width in [280.0, 320.0, 360.0]) {
    for (final scale in [1.0, 1.15]) {
      for (final status in ['placed', 'shipped', 'delivered']) {
        testWidgets('order timeline fits $width px at scale $scale ($status)', (tester) async {
          tester.view.physicalSize = Size(width * 3, 800 * 3);
          tester.view.devicePixelRatio = 3;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(MaterialApp(
            theme: AppTheme.light(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: OrderTimeline(status: status),
              ),
            ),
          ));
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
