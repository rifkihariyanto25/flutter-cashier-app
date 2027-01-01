import 'package:material_ui/material_ui.dart';

import 'cart.dart';
import 'product.dart';

class QuantityStepper extends StatelessWidget {
  const QuantityStepper({super.key, required this.cart, required this.product});

  final Cart cart;
  final Product product;

  @override
  Widget build(BuildContext context) {
    final quantity = cart.quantityOf(product);
    final style = IconButton.styleFrom(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: () => cart.setQuantity(product, quantity - 1),
          style: style,
          icon: const Icon(Icons.remove_rounded),
          tooltip: 'Kurangi ${product.name}',
        ),
        Text(
          ' $quantity ',
          semanticsLabel: 'Jumlah $quantity',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        IconButton(
          onPressed: () => cart.setQuantity(product, quantity + 1),
          style: style,
          icon: const Icon(Icons.add_rounded),
          tooltip: 'Tambah ${product.name}',
        ),
      ],
    );
  }
}
