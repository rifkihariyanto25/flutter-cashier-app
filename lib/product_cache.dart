import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'product.dart';

/// The last products received from the server, for selling without internet.
class CachedProducts {
  const CachedProducts(this.products, this.time);

  static const _key = 'products';

  final List<Product> products;
  final DateTime time;

  /// Null when nothing was saved yet, or when it can no longer be read.
  static Future<CachedProducts?> load() async {
    try {
      final saved = await SharedPreferencesAsync().getString(_key);
      if (saved == null) return null;
      final json = jsonDecode(saved) as Map<String, dynamic>;
      return CachedProducts([
        for (final item in json['products'] as List)
          Product.fromJson(item as Map<String, dynamic>),
      ], DateTime.parse(json['time'] as String).toLocal());
    } catch (_) {
      return null;
    }
  }

  Future<void> save() => SharedPreferencesAsync().setString(
    _key,
    jsonEncode({'time': time.toUtc().toIso8601String(), 'products': products}),
  );
}
