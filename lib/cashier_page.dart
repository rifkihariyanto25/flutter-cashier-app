import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'cart.dart';
import 'checkout_page.dart';
import 'product.dart';
import 'product_cache.dart';
import 'product_detail_page.dart';
import 'product_image.dart';
import 'receipt_page.dart';
import 'report_page.dart';
import 'rupiah.dart';
import 'sale_queue.dart';
import 'server.dart';
import 'shop_api.dart';
import 'shop_name.dart';
import 'theme.dart';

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
  String _shopName = '';
  DateTime? _loadedAt;

  /// When the products on screen were received, if the last attempt failed.
  DateTime? _staleSince;
  String _staleReason = '';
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

  Future<void> _loadName() async {
    final name = await loadShopName();
    if (mounted) setState(() => _shopName = name ?? '');
  }

  Future<void> _start() async {
    _loadName();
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
        _staleReason = e.unreachable ? 'Belum terhubung.' : e.message;
        _staleSince = _loadedAt ?? cachedAt ?? _staleSince;
      });
    }
  }

  void _retry() {
    setState(() => _error = null);
    _load();
  }

  Future<void> _open(Widget page) async {
    final api = widget.queue.api;
    final server = (api.baseUrl, api.password);
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => page),
    );
    // The receipt and the report can both change it
    _loadName();
    if (server != (api.baseUrl, api.password)) _refresh();
  }

  Future<void> _setServer() async {
    if (await askServer(context, widget.queue) && mounted) _retry();
  }

  Future<void> _refresh() async {
    await widget.queue.send();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // The products scroll on behind the bar
      extendBody: true,
      appBar: AppBar(
        title: Text(
          _shopName.isEmpty ? 'Laci' : _shopName,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        actions: [
          IconButton(
            onPressed: () => _open(
              ReportPage(queue: widget.queue, products: _products ?? const []),
            ),
            icon: const Icon(Icons.bar_chart_rounded),
            tooltip: 'Laporan dan transaksi',
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: _cart,
          builder: (context, _) => Column(
            children: [
              ?_notice(),
              Expanded(child: _body(context)),
            ],
          ),
        ),
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: _cart,
        builder: (context, _) =>
            _cart.isEmpty ? const SizedBox.shrink() : _bar(context),
      ),
    );
  }

  Widget _bar(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final roomy =
        MediaQuery.sizeOf(context).width >= 360 &&
        MediaQuery.textScalerOf(context).scale(1) <= 1.3;
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Material(
        color: colors.inverseSurface,
        shape: const StadiumBorder(),
        elevation: 6,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              if (roomy) ...[
                const SizedBox(width: 6),
                for (final line in _cart.lines.take(3))
                  Align(
                    widthFactor: 0.7,
                    heightFactor: 1,
                    child: CircleAvatar(
                      radius: 23,
                      backgroundColor: colors.inverseSurface,
                      child: CircleAvatar(
                        radius: 21,
                        backgroundColor: productColor(context, line.product.id),
                        child: ProductImage(
                          name: line.product.name,
                          url: widget.queue.api.photoOf(line.product),
                          size: 30,
                        ),
                      ),
                    ),
                  ),
              ],
              const SizedBox(width: 14),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_cart.count} barang',
                        style: TextStyle(
                          fontSize: 14,
                          color: colors.onInverseSurface,
                        ),
                      ),
                      Amount(
                        formatRupiah(_cart.total),
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: colors.onInverseSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () =>
                    _open(CheckoutPage(queue: widget.queue, cart: _cart)),
                child: const Text('Bayar'),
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
        '$_staleReason Produk dari ${formatSaleTime(context, stale)}.',
    ];
    if (lines.isEmpty) return null;
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: colors.tertiaryContainer,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Text(
          lines.join('\n'),
          style: TextStyle(color: colors.onTertiaryContainer),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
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
              const SizedBox(height: 8),
              TextButton(
                onPressed: _setServer,
                child: const Text('Atur server'),
              ),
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
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: TextField(
            onChanged: (value) => setState(() => _query = value),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Cari barang',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surfaceContainerLow,
              border: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(28)),
                borderSide: BorderSide.none,
              ),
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
                : _grid(context, visible),
          ),
        ),
      ],
    );
  }

  Widget _grid(BuildContext context, List<Product> products) {
    final scaler = MediaQuery.textScalerOf(context);
    return GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        // Two columns on a phone, one when the text is very large
        maxCrossAxisExtent: scaler.scale(1) > 1.4 ? 480 : 240,
        mainAxisExtent: scaler.scale(70) + 78,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
      ),
      itemCount: products.length,
      itemBuilder: (context, index) => _tile(context, products[index]),
    );
  }

  Widget _tile(BuildContext context, Product product) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final url = widget.queue.api.photoOf(product);
    final quantity = _cart.quantityOf(product);
    final stock = widget.queue.stockOf(product);
    return Material(
      color: productColor(context, product.id),
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        onTapHint: 'menambah',
        onLongPressHint: 'melihat detail',
        child: InkWell(
          onTap: () => _cart.setQuantity(product, quantity + 1),
          onLongPress: () =>
              _open(ProductDetailPage(product: product, imageUrl: url)),
          child: Stack(
            children: [
              PositionedDirectional(
                end: 6,
                bottom: 6,
                child: ProductImage(name: product.name, url: url, size: 74),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 11, 12, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(height: 1.2),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        children: [
                          Text(formatRupiah(product.price)),
                          if (stock != null && stock <= Product.lowStock) ...[
                            const SizedBox(width: 8),
                            Text(
                              stock > 0 ? 'sisa $stock' : 'habis',
                              style: TextStyle(
                                color: colors.error,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              PositionedDirectional(
                start: 8,
                bottom: 8,
                child: _count(context, product, quantity),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Tapping anywhere on the product adds one, so only the minus is a button.
  Widget _count(BuildContext context, Product product, int quantity) {
    final colors = Theme.of(context).colorScheme;
    final chosen = quantity > 0;
    final color = chosen ? colors.onInverseSurface : colors.onSurface;
    return Material(
      color: chosen ? colors.inverseSurface : colors.surfaceContainerLow,
      shape: const StadiumBorder(),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (chosen) ...[
            IconButton(
              onPressed: () => _cart.setQuantity(product, quantity - 1),
              style: IconButton.styleFrom(
                backgroundColor: Colors.transparent,
                foregroundColor: color,
              ),
              icon: const Icon(Icons.remove_rounded),
              tooltip: 'Kurangi ${product.name}',
            ),
            Text(
              '$quantity',
              semanticsLabel: 'Jumlah $quantity',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
          Padding(
            padding: EdgeInsets.fromLTRB(chosen ? 6 : 11, 11, 11, 11),
            child: Icon(Icons.add_rounded, color: color, size: 26),
          ),
        ],
      ),
    );
  }
}
