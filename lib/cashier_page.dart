import 'package:material_ui/material_ui.dart';

import 'cart.dart';
import 'checkout_page.dart';
import 'product.dart';
import 'product_detail_page.dart';
import 'product_image.dart';
import 'quantity_stepper.dart';
import 'rupiah.dart';
import 'sales_page.dart';
import 'shop_api.dart';

class CashierPage extends StatefulWidget {
  const CashierPage({super.key, required this.api});

  final ShopApi api;

  @override
  State<CashierPage> createState() => _CashierPageState();
}

class _CashierPageState extends State<CashierPage> {
  final _cart = Cart();
  List<Product>? _products;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _cart.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final products = await widget.api.fetchProducts();
      if (!mounted) return;
      setState(() {
        _products = products;
        _error = null;
      });
      _cart.refresh(products);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
      // Keep the old list on screen when only a refresh failed.
      if (_products != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  void _retry() {
    setState(() => _error = null);
    _load();
  }

  Future<void> _checkOut() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) =>
            CheckoutPage(api: widget.api, cart: _cart, onReload: _load),
      ),
    );
    _load();
  }

  Future<void> _openSales() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => SalesPage(api: widget.api)),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kasir'),
        actions: [
          IconButton(
            onPressed: _openSales,
            icon: const Icon(Icons.receipt_long),
            tooltip: 'Transaksi terbaru',
          ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _cart,
          builder: (context, _) => Column(
            children: [
              Expanded(child: _body()),
              if (!_cart.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _checkOut,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.all(16),
                      ),
                      child: Text(
                        'Bayar ${_cart.count} barang, '
                        '${formatRupiah(_cart.total)}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body() {
    final products = _products;
    if (products == null) {
      if (_error == null) {
        return const Center(child: CircularProgressIndicator());
      }
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(onPressed: _retry, child: const Text('Coba lagi')),
            ],
          ),
        ),
      );
    }

    final query = _query.trim().toLowerCase();
    final visible = products
        .where((product) => product.name.toLowerCase().contains(query))
        .toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            onChanged: (value) => setState(() => _query = value),
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              labelText: 'Cari produk',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: visible.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(32),
                    children: [
                      Text(
                        products.isEmpty
                            ? 'Belum ada produk. Tambahkan produk di backend, lalu tarik untuk memuat ulang.'
                            : 'Tidak ada produk yang cocok.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: visible.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1),
                    itemBuilder: (context, index) => _tile(visible[index]),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _tile(Product product) {
    final url = product.imagePath == null
        ? null
        : widget.api.imageUrl(product.imagePath!);

    final quantity = _cart.quantityOf(product);
    final stock = product.stock;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Tooltip(
        message: 'Lihat detail ${product.name}',
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) =>
                  ProductDetailPage(product: product, imageUrl: url),
            ),
          ),
          child: ProductImage(url: url, size: 56),
        ),
      ),
      title: Text(product.name),
      subtitle: Text(
        stock == null
            ? formatRupiah(product.price)
            : '${formatRupiah(product.price)}, stok $stock',
      ),
      trailing: quantity == 0
          ? null
          : QuantityStepper(cart: _cart, product: product),
      onTap: () => _cart.setQuantity(product, quantity + 1),
    );
  }
}
