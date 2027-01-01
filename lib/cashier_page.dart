import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'cart.dart';
import 'checkout_page.dart';
import 'product.dart';
import 'product_cache.dart';
import 'product_detail_page.dart';
import 'product_image.dart';
import 'quantity_stepper.dart';
import 'receipt_page.dart';
import 'report_page.dart';
import 'rupiah.dart';
import 'sale_queue.dart';
import 'shop_api.dart';

class CashierPage extends StatefulWidget {
  const CashierPage({super.key, required this.queue});

  final SaleQueue queue;

  @override
  State<CashierPage> createState() => _CashierPageState();
}

class _CashierPageState extends State<CashierPage> {
  final _cart = Cart();
  List<Product>? _products;
  String? _error;
  String _query = '';
  DateTime? _loadedAt;

  /// When the products on screen were received, if the last attempt failed.
  DateTime? _staleSince;
  int _synced = 0;
  late final Timer _timer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _synced = widget.queue.synced;
    widget.queue.addListener(_queueChanged);
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _sync());
    _lifecycle = AppLifecycleListener(onResume: _sync);
    _start();
  }

  @override
  void dispose() {
    _timer.cancel();
    _lifecycle.dispose();
    widget.queue.removeListener(_queueChanged);
    _cart.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final cached = await CachedProducts.load();
    if (!mounted) return;
    if (cached != null) _show(cached.products);
    _sync();
    await _load(cachedAt: cached?.time);
  }

  void _sync() {
    if (widget.queue.waiting > 0) widget.queue.send();
    if (_staleSince != null) _load();
  }

  void _queueChanged() {
    setState(() {});
    if (_synced == widget.queue.synced) return;
    _synced = widget.queue.synced;
    _load();
  }

  void _show(List<Product> products) {
    setState(() => _products = products);
    _cart.refresh(products);
  }

  Future<void> _load({DateTime? cachedAt}) async {
    try {
      final products = await widget.queue.api.fetchProducts();
      if (!mounted) return;
      _show(products);
      setState(() {
        _loadedAt = DateTime.now();
        _staleSince = null;
        _error = null;
      });
      try {
        await CachedProducts(products, _loadedAt!).save();
      } catch (_) {
        // Selling still works, only the next start without internet will not
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _staleSince = _loadedAt ?? cachedAt ?? _staleSince;
      });
    }
  }

  void _retry() {
    setState(() => _error = null);
    _load();
  }

  void _open(Widget page) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));

  Future<void> _refresh() async {
    await widget.queue.send();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kasir'),
        actions: [
          IconButton(
            onPressed: () => _open(
              ReportPage(queue: widget.queue, products: _products ?? const []),
            ),
            icon: const Icon(Icons.bar_chart),
            tooltip: 'Laporan dan transaksi',
          ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _cart,
          builder: (context, _) => Column(
            children: [
              ?_notice(),
              Expanded(child: _body()),
              if (!_cart.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () =>
                          _open(CheckoutPage(queue: widget.queue, cart: _cart)),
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

  Widget? _notice() {
    final waiting = widget.queue.waiting;
    final stale = _staleSince;
    final rejected = widget.queue.rejected;
    final lines = [
      if (rejected > 0)
        '$rejected transaksi ditolak server. Buka laporan untuk melihatnya.',
      if (waiting > 0)
        '$waiting transaksi belum terkirim. Dikirim otomatis saat terhubung.',
      if (stale != null)
        'Belum terhubung. Produk dari ${formatSaleTime(context, stale)}.',
    ];
    if (lines.isEmpty) return null;
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        color: colors.secondaryContainer,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Text(
          lines.join('\n'),
          style: TextStyle(color: colors.onSecondaryContainer),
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
            onRefresh: _refresh,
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
        : widget.queue.api.imageUrl(product.imagePath!);

    final quantity = _cart.quantityOf(product);
    final stock = widget.queue.stockOf(product);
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
            : '${formatRupiah(product.price)}, stok $stock'
                  '${stock <= Product.lowStock ? ', menipis' : ''}',
      ),
      trailing: quantity == 0
          ? null
          : QuantityStepper(cart: _cart, product: product),
      onTap: () => _cart.setQuantity(product, quantity + 1),
    );
  }
}
