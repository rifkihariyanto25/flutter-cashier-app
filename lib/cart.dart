import 'dart:math';

import 'package:flutter/foundation.dart';

import 'product.dart';

class CartLine {
  const CartLine(this.product, this.quantity);

  final Product product;
  final int quantity;

  num get subtotal => product.price * quantity;
}

class Cart extends ChangeNotifier {
  static const maxQuantity = 10000;

  final Map<int, CartLine> _lines = {};

  List<CartLine> get lines => List.unmodifiable(_lines.values);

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
    notifyListeners();
  }

  void clear() {
    _lines.clear();
    notifyListeners();
  }

  /// Applies new prices and stock, and drops products that no longer exist.
  void refresh(List<Product> products) {
    final byId = {for (final product in products) product.id: product};
    for (final line in lines) {
      final product = byId[line.product.id];
      if (product == null) {
        _lines.remove(line.product.id);
      } else {
        _lines[product.id] = CartLine(product, line.quantity);
      }
    }
    notifyListeners();
  }
}
