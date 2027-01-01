import 'dart:math';

import 'package:flutter/foundation.dart';

import 'product.dart';

class CartLine {
  const CartLine(this.product, this.quantity);

  final Product product;
  final int quantity;

  num get subtotal => product.price * quantity;

  bool get exceedsStock {
    final stock = product.stock;
    return stock != null && quantity > stock;
  }
}

class Cart extends ChangeNotifier {
  static const maxQuantity = 10000;

  final Map<int, CartLine> _lines = {};
  String _code = _newCode();

  List<CartLine> get lines => List.unmodifiable(_lines.values);

  /// Identifies this sale on the server, so sending it again is harmless.
  /// Any change to the cart makes it a different sale.
  String get code => _code;

  bool get isEmpty => _lines.isEmpty;

  int get count =>
      _lines.values.fold(0, (total, line) => total + line.quantity);

  num get total =>
      _lines.values.fold(0, (total, line) => total + line.subtotal);

  int quantityOf(Product product) => _lines[product.id]?.quantity ?? 0;

  void setQuantity(Product product, int quantity) {
    if (quantity <= 0) {
      _lines.remove(product.id);
    } else {
      _lines[product.id] = CartLine(product, min(quantity, maxQuantity));
    }
    _changed();
  }

  void clear() {
    _lines.clear();
    _changed();
  }

  /// Applies new prices and stock, and drops products that no longer exist.
  void refresh(List<Product> products) {
    final byId = {for (final product in products) product.id: product};
    var changed = false;
    for (final line in lines) {
      final product = byId[line.product.id];
      if (product == null) {
        _lines.remove(line.product.id);
      } else {
        _lines[product.id] = CartLine(product, line.quantity);
      }
      changed |= product?.price != line.product.price;
    }
    // Stock alone does not change what is being sold
    changed ? _changed() : notifyListeners();
  }

  void _changed() {
    _code = _newCode();
    notifyListeners();
  }

  /// A random (version 4) UUID.
  static String _newCode() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = bytes[6] & 0x0f | 0x40;
    bytes[8] = bytes[8] & 0x3f | 0x80;
    final hex = [for (final b in bytes) b.toRadixString(16).padLeft(2, '0')]
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
