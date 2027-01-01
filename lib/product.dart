/// One product as sent by laravel-cashier-api (`GET /api/product`).
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.price,
    this.stock,
    this.description,
    this.imagePath,
  });

  final int id;
  final String name;
  final num price;

  /// At this stock or less, the product needs to be ordered again.
  static const lowStock = 5;

  /// Null when the shop does not count this product.
  final int? stock;
  final String? description;
  final String? imagePath;

  Map<String, dynamic> toJson() => {
    'id': id,
    'nama': name,
    'harga': price,
    'stok': stock,
    'deskripsi': description,
    'image_path': imagePath,
  };

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as int,
      name: json['nama'] as String,
      // The column is a decimal: MySQL sends "75000.00", SQLite sends 75000.
      price: num.parse(json['harga'].toString()),
      stock: json['stok'] as int?,
      description: json['deskripsi'] as String?,
      imagePath: json['image_path'] as String?,
    );
  }
}
