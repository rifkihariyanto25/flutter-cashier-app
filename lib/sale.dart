class SaleItem {
  const SaleItem({
    required this.name,
    required this.price,
    required this.quantity,
  });

  factory SaleItem.fromJson(Map<String, dynamic> json) => SaleItem(
    name: json['nama'] as String,
    price: num.parse(json['harga'].toString()),
    quantity: json['jumlah'] as int,
  );

  final String name;
  final num price;
  final int quantity;
}

/// One recorded sale as sent by laravel-product-api.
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
    time: DateTime.parse(json['created_at'] as String).toLocal(),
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
}
