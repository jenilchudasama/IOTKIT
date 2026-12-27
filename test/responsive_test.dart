import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iot_kit/core/theme/app_theme.dart';
import 'package:iot_kit/data/models/models.dart';
import 'package:iot_kit/shared/widgets/product_card.dart';
import 'package:iot_kit/shared/widgets/states.dart';

// Same column rule as the shop grid. Any RenderFlex overflow fails the test.
int _cols(double w) => w < 600 ? 2 : (w < 900 ? 3 : 4);

Map<String, dynamic> _json() => {
      'id': 'p1',
      'name': 'ESP32 Dev Kit with a fairly long product name to wrap',
      'slug': 'esp32',
      'mrp': '1999.00',
      'price': 1499,
      'gst_percent': '18.00',
      'stock': 3,
      'brand': 'Espressif',
      'images': <String>[],
    };

void main() {
  for (final width in [360.0, 768.0, 1280.0]) {
    for (final scale in [1.0, 1.15]) {
      testWidgets('shop grid fits $width px at text scale $scale', (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);

        final product = Product.fromJson(_json());
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Scaffold(
              body: LayoutBuilder(
                builder: (context, c) {
                  final cols = _cols(c.maxWidth);
                  final itemWidth = (c.maxWidth - 12 * (cols - 1)) / cols;
                  final infoHeight = 150 * MediaQuery.textScalerOf(context).scale(14) / 14;
                  return GridView.count(
                    crossAxisCount: cols,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: itemWidth / (itemWidth + infoHeight),
                    children: [
                      for (var i = 0; i < 4; i++) const ProductCardSkeleton(),
                      ProductCard(product: product),
                      ProductCard(product: product),
                    ],
                  );
                },
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('empty state with action fits 360 px', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: EmptyView(
            title: 'Your cart is empty',
            body: 'Add a kit from the shop to get started.',
            actionLabel: 'Browse kits',
            onAction: () {},
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
