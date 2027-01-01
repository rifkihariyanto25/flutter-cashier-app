import 'package:material_ui/material_ui.dart';

import 'product.dart';
import 'product_image.dart';
import 'rupiah.dart';

class ProductDetailPage extends StatelessWidget {
  const ProductDetailPage({super.key, required this.product, this.imageUrl});

  final Product product;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final description = product.description?.trim() ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Produk')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(child: ProductImage(url: imageUrl, size: 240)),
            const SizedBox(height: 24),
            Text(product.name, style: text.headlineSmall),
            const SizedBox(height: 8),
            Text(formatRupiah(product.price), style: text.titleLarge),
            const SizedBox(height: 8),
            Text('Stok: ${product.stock ?? 'tidak dihitung'}'),
            const SizedBox(height: 16),
            Text(description.isEmpty ? 'Tidak ada deskripsi.' : description),
          ],
        ),
      ),
    );
  }
}
