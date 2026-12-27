// Plain models. Every fromJson accepts numbers as num or as text, because
// PostgREST can return numeric columns either way.

double _num(Object? v, [double fallback = 0]) {
  if (v is num) return v.toDouble();
  return double.tryParse('${v ?? ''}') ?? fallback;
}

int _int(Object? v, [int fallback = 0]) {
  if (v is num) return v.toInt();
  return int.tryParse('${v ?? ''}') ?? fallback;
}

String _str(Object? v, [String fallback = '']) => v == null ? fallback : '$v';

List<String> _strList(Object? v) => v is List ? v.map((e) => '$e').toList() : const [];

class Spec {
  const Spec({required this.key, required this.value});

  final String key;
  final String value;

  factory Spec.fromJson(Map<String, dynamic> j) => Spec(key: _str(j['key']), value: _str(j['value']));

  Map<String, dynamic> toJson() => {'key': key, 'value': value};
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.slug,
    required this.brand,
    required this.shortDesc,
    required this.longDesc,
    required this.categoryId,
    required this.mrp,
    required this.price,
    required this.gstPercent,
    required this.stock,
    required this.sku,
    required this.specs,
    required this.includes,
    required this.tags,
    required this.images,
    required this.videoUrl,
    required this.datasheetUrl,
    required this.isFeatured,
    required this.isActive,
  });

  final String id;
  final String name;
  final String slug;
  final String brand;
  final String shortDesc;
  final String longDesc;
  final String? categoryId;
  final double mrp;
  final double price;
  final double gstPercent;
  final int stock;
  final String sku;
  final List<Spec> specs;
  final List<String> includes;
  final List<String> tags;
  final List<String> images;
  final String videoUrl;
  final String datasheetUrl;
  final bool isFeatured;
  final bool isActive;

  bool get inStock => stock > 0;
  bool get lowStock => stock > 0 && stock < 5;
  bool get onSale => mrp > price;

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: _str(j['id']),
        name: _str(j['name']),
        slug: _str(j['slug']),
        brand: _str(j['brand']),
        shortDesc: _str(j['short_desc']),
        longDesc: _str(j['long_desc']),
        categoryId: j['category_id'] as String?,
        mrp: _num(j['mrp']),
        price: _num(j['price']),
        gstPercent: _num(j['gst_percent'], 18),
        stock: _int(j['stock']),
        sku: _str(j['sku']),
        specs: j['specs'] is List
            ? (j['specs'] as List)
                .whereType<Map>()
                .map((e) => Spec.fromJson(Map<String, dynamic>.from(e)))
                .toList()
            : const [],
        includes: _strList(j['includes']),
        tags: _strList(j['tags']),
        images: _strList(j['images']),
        videoUrl: _str(j['video_url']),
        datasheetUrl: _str(j['datasheet_url']),
        isFeatured: j['is_featured'] == true,
        isActive: j['is_active'] != false,
      );
}

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.slug,
    required this.sortOrder,
    required this.isActive,
    this.level = 'easy',
  });

  final String id;
  final String name;
  final String slug;
  final int sortOrder;
  final bool isActive;
  final String level; // easy, moderate or pro

  factory Category.fromJson(Map<String, dynamic> j) => Category(
        id: _str(j['id']),
        name: _str(j['name']),
        slug: _str(j['slug']),
        sortOrder: _int(j['sort_order']),
        isActive: j['is_active'] != false,
        level: _str(j['level'], 'easy'),
      );
}

class PromoBanner {
  const PromoBanner({required this.id, required this.imagePath, required this.title, required this.sortOrder, required this.isActive});

  final String id;
  final String imagePath;
  final String title;
  final int sortOrder;
  final bool isActive;

  factory PromoBanner.fromJson(Map<String, dynamic> j) => PromoBanner(
        id: _str(j['id']),
        imagePath: _str(j['image_path']),
        title: _str(j['title']),
        sortOrder: _int(j['sort_order']),
        isActive: j['is_active'] != false,
      );
}

class StoreSettings {
  const StoreSettings({
    required this.storeName,
    required this.supportEmail,
    required this.supportPhone,
    required this.shippingFee,
    required this.freeShippingAbove,
    required this.codEnabled,
    required this.announcement,
  });

  final String storeName;
  final String supportEmail;
  final String supportPhone;
  final double shippingFee;
  final double freeShippingAbove;
  final bool codEnabled;
  final String announcement;

  static const defaults = StoreSettings(
    storeName: 'IOT KIT',
    supportEmail: '',
    supportPhone: '',
    shippingFee: 50,
    freeShippingAbove: 999,
    codEnabled: false,
    announcement: '',
  );

  factory StoreSettings.fromJson(Map<String, dynamic> j) => StoreSettings(
        storeName: _str(j['store_name'], 'IOT KIT'),
        supportEmail: _str(j['support_email']),
        supportPhone: _str(j['support_phone']),
        shippingFee: _num(j['shipping_fee'], 50),
        freeShippingAbove: _num(j['free_shipping_above'], 999),
        codEnabled: j['cod_enabled'] == true,
        announcement: _str(j['announcement']),
      );
}

class CartRow {
  const CartRow({required this.productId, required this.qty});

  final String productId;
  final int qty;

  factory CartRow.fromJson(Map<String, dynamic> j) => CartRow(
        productId: _str(j['product_id']),
        qty: _int(j['qty'], 1),
      );
}

class AppOrder {
  const AppOrder({
    required this.id,
    required this.status,
    required this.subtotal,
    required this.shipping,
    required this.tax,
    required this.total,
    required this.courier,
    required this.trackingNo,
    required this.createdAt,
    required this.items,
    this.deliveredAt,
    this.address = const {},
    this.cancelReason = '',
  });

  final String id;
  final String status;
  final double subtotal;
  final double shipping;
  final double tax;
  final double total;
  final String courier;
  final String trackingNo;
  final DateTime createdAt;
  final List<Map<String, dynamic>> items;
  final DateTime? deliveredAt;
  /// Delivery address typed at checkout: full_name, phone, line1, line2, city, state, pin.
  final Map<String, dynamic> address;
  final String cancelReason;

  // Customers may report an incorrect product for 48 hours after delivery.
  bool get canReport =>
      deliveredAt != null && DateTime.now().toUtc().isBefore(deliveredAt!.toUtc().add(const Duration(hours: 48)));

  static const statuses = ['placed', 'confirmed', 'packed', 'shipped', 'delivered', 'cancelled'];

  factory AppOrder.fromJson(Map<String, dynamic> j) => AppOrder(
        id: _str(j['id']),
        status: _str(j['status'], 'placed'),
        subtotal: _num(j['subtotal']),
        shipping: _num(j['shipping']),
        tax: _num(j['tax']),
        total: _num(j['total']),
        courier: _str(j['courier']),
        trackingNo: _str(j['tracking_no']),
        createdAt: DateTime.tryParse(_str(j['created_at'])) ?? DateTime.now(),
        cancelReason: _str(j['cancel_reason']),
        deliveredAt: DateTime.tryParse(_str(j['delivered_at'])),
        items: j['items'] is List
            ? (j['items'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
            : const [],
        address: j['address'] is Map ? Map<String, dynamic>.from(j['address'] as Map) : const {},
      );
}

class ReturnRequest {
  const ReturnRequest({
    required this.id,
    required this.orderId,
    required this.reason,
    required this.photoPaths,
    required this.videoPath,
    required this.status,
    required this.adminNote,
    required this.createdAt,
  });

  final String id;
  final String orderId;
  final String reason;
  final List<String> photoPaths;
  final String videoPath;
  final String status;
  final String adminNote;
  final DateTime createdAt;

  factory ReturnRequest.fromJson(Map<String, dynamic> j) => ReturnRequest(
        id: _str(j['id']),
        orderId: _str(j['order_id']),
        reason: _str(j['reason']),
        photoPaths: _strList(j['photo_paths']),
        videoPath: _str(j['video_path']),
        status: _str(j['status'], 'submitted'),
        adminNote: _str(j['admin_note']),
        createdAt: DateTime.tryParse(_str(j['created_at'])) ?? DateTime.now(),
      );
}

class ShipmentEvent {
  const ShipmentEvent({required this.eventAt, required this.location, required this.note});

  final DateTime eventAt;
  final String location;
  final String note;

  factory ShipmentEvent.fromJson(Map<String, dynamic> j) => ShipmentEvent(
        eventAt: DateTime.tryParse(_str(j['event_at'])) ?? DateTime.now(),
        location: _str(j['location']),
        note: _str(j['note']),
      );
}

class TrackingResult {
  const TrackingResult({
    required this.orderId,
    required this.status,
    required this.courier,
    required this.trackingNo,
    required this.events,
  });

  final String orderId;
  final String status;
  final String courier;
  final String trackingNo;
  final List<ShipmentEvent> events;

  factory TrackingResult.fromJson(Map<String, dynamic> j) => TrackingResult(
        orderId: _str(j['order_id']),
        status: _str(j['status']),
        courier: _str(j['courier']),
        trackingNo: _str(j['tracking_no']),
        events: [for (final e in (j['events'] as List? ?? const [])) ShipmentEvent.fromJson(Map<String, dynamic>.from(e as Map))],
      );
}

class AppInvoice {
  const AppInvoice({
    required this.id,
    required this.orderId,
    required this.invoiceNo,
    required this.billToName,
    required this.billToPhone,
    required this.billToAddress,
    required this.sellerName,
    required this.sellerGstin,
    required this.sellerAddress,
    required this.notes,
    required this.items,
    required this.subtotal,
    required this.shipping,
    required this.tax,
    required this.total,
    required this.createdAt,
  });

  final String id;
  final String orderId;
  final String invoiceNo;
  final String billToName;
  final String billToPhone;
  final String billToAddress;
  final String sellerName;
  final String sellerGstin;
  final String sellerAddress;
  final String notes;
  final List<Map<String, dynamic>> items;
  final double subtotal;
  final double shipping;
  final double tax;
  final double total;
  final DateTime createdAt;

  factory AppInvoice.fromJson(Map<String, dynamic> j) => AppInvoice(
        id: _str(j['id']),
        orderId: _str(j['order_id']),
        invoiceNo: _str(j['invoice_no']),
        billToName: _str(j['bill_to_name']),
        billToPhone: _str(j['bill_to_phone']),
        billToAddress: _str(j['bill_to_address']),
        sellerName: _str(j['seller_name'], 'IOT KIT'),
        sellerGstin: _str(j['seller_gstin']),
        sellerAddress: _str(j['seller_address']),
        notes: _str(j['notes']),
        items: j['items'] is List ? (j['items'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : const [],
        subtotal: _num(j['subtotal']),
        shipping: _num(j['shipping']),
        tax: _num(j['tax']),
        total: _num(j['total']),
        createdAt: DateTime.tryParse(_str(j['created_at'])) ?? DateTime.now(),
      );
}

class AppNotification {
  const AppNotification({required this.id, required this.title, required this.body, required this.createdAt, required this.read});

  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool read;

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: _str(j['id']),
        title: _str(j['title']),
        body: _str(j['body']),
        createdAt: DateTime.tryParse(_str(j['created_at'])) ?? DateTime.now(),
        read: j['read_at'] != null,
      );
}
