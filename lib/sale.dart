import 'dart:math';

class SaleItem {
  const SaleItem({
    this.productId,
    required this.name,
    required this.price,
    required this.quantity,
  });

  factory SaleItem.fromJson(Map<String, dynamic> json) => SaleItem(
    productId: json['product_id'] as int?,
    name: json['nama'] as String,
    price: num.parse(json['harga'].toString()),
    quantity: json['jumlah'] as int,
  );

  final int? productId;
  final String name;
  final num price;
  final int quantity;

  Map<String, dynamic> toJson() => {
    'product_id': productId,
    'nama': name,
    'harga': price,
    'jumlah': quantity,
  };
}

/// One sale, in the same JSON shape on this device and on the server.
class Sale {
  const Sale({
    required this.code,
    required this.total,
    required this.paid,
    required this.time,
    required this.cancelled,
    required this.items,
  });

  factory Sale.fromJson(Map<String, dynamic> json) => Sale(
    code: json['kode'] as String,
    total: num.parse(json['total'].toString()),
    paid: num.parse(json['dibayar'].toString()),
    time: DateTime.parse(json['waktu'] as String).toLocal(),
    cancelled: json['dibatalkan_pada'] != null,
    items: [
      for (final item in json['items'] as List)
        SaleItem.fromJson(item as Map<String, dynamic>),
    ],
  );

  final String code;
  final num total;
  final num paid;
  final DateTime time;
  final bool cancelled;
  final List<SaleItem> items;

  num get change => paid - total;

  Sale asCancelled() => Sale(
    code: code,
    total: total,
    paid: paid,
    time: time,
    cancelled: true,
    items: items,
  );

  Map<String, dynamic> toJson() => {
    'kode': code,
    'total': total,
    'dibayar': paid,
    'waktu': time.toUtc().toIso8601String(),
    'items': items,
  };
}

/// A random (version 4) UUID. It identifies a sale on the server, so sending
/// the same sale again is harmless.
String newSaleCode() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = bytes[6] & 0x0f | 0x40;
  bytes[8] = bytes[8] & 0x3f | 0x80;
  final hex = [for (final b in bytes) b.toRadixString(16).padLeft(2, '0')]
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
