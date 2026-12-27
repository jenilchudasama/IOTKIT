import 'package:flutter_test/flutter_test.dart';
import 'package:iot_kit/core/config/formatters.dart';
import 'package:iot_kit/data/models/models.dart';
import 'package:iot_kit/features/cart/cart_screen.dart';

Map<String, dynamic> _productJson({Object? price = 1499, Object? stock = 3, bool? active}) => {
      'id': 'p1',
      'name': 'ESP32 Dev Kit',
      'slug': 'esp32-dev-kit',
      'mrp': '1999.00',
      'price': price,
      'gst_percent': '18.00',
      'stock': stock,
      'specs': [
        {'key': 'Voltage', 'value': '3.3 V'},
      ],
      'includes': ['Board', 'USB cable'],
      'images': ['products/a.webp'],
      'tags': ['wifi'],
      'is_active': ?active,
    };

void main() {
  test('Product parses numeric text and lists', () {
    final p = Product.fromJson(_productJson());
    expect(p.mrp, 1999.0);
    expect(p.price, 1499.0);
    expect(p.gstPercent, 18.0);
    expect(p.stock, 3);
    expect(p.lowStock, isTrue);
    expect(p.onSale, isTrue);
    expect(p.specs.single.key, 'Voltage');
    expect(p.includes, ['Board', 'USB cable']);
  });

  test('Product defaults to active when is_active is missing', () {
    expect(Product.fromJson(_productJson()).isActive, isTrue);
    expect(Product.fromJson(_productJson(active: false)).isActive, isFalse);
  });

  test('out of stock product is not in stock', () {
    final p = Product.fromJson(_productJson(stock: 0));
    expect(p.inStock, isFalse);
    expect(p.lowStock, isFalse);
  });

  test('formatInr shows whole rupees without decimals', () {
    expect(formatInr(1499), '₹1,499');
    expect(formatInr(1499.5), '₹1,499.50');
  });

  test('slugify makes url-safe slugs', () {
    expect(slugify('  Wi-Fi Module 2.4 GHz '), 'wi-fi-module-2-4-ghz');
    expect(slugify('!!!'), '');
  });

  test('buildCartLines skips missing and inactive products', () {
    final live = Product.fromJson(_productJson());
    final hidden = Product.fromJson({..._productJson(), 'id': 'p2', 'is_active': false});
    final lines = buildCartLines(
      const [CartRow(productId: 'p1', qty: 2), CartRow(productId: 'p2', qty: 1), CartRow(productId: 'p3', qty: 1)],
      [live, hidden],
    );
    expect(lines.length, 1);
    expect(lines.single.lineTotal, 2998);
  });

  test('AppOrder falls back safely on bad input', () {
    final o = AppOrder.fromJson({'id': 'o1', 'total': '250.5', 'created_at': 'not a date', 'items': null});
    expect(o.total, 250.5);
    expect(o.items, isEmpty);
    expect(o.status, 'placed');
  });
}
