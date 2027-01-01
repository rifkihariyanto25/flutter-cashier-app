import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'product.dart';
import 'product_image.dart';
import 'receipt_page.dart';
import 'report.dart';
import 'rupiah.dart';
import 'sale.dart';
import 'sale_queue.dart';
import 'server.dart';
import 'shop_api.dart';
import 'shop_name.dart';
import 'theme.dart';

class ReportPage extends StatefulWidget {
  const ReportPage({super.key, required this.queue, required this.products});

  final SaleQueue queue;
  final List<Product> products;

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  /// First and last day, both included.
  late DateTimeRange _days = _lastDays(1);
  ({Report report, List<Sale> sales})? _data;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  static DateTimeRange _lastDays(int count) {
    final now = DateTime.now();
    return DateTimeRange(
      start: DateTime(now.year, now.month, now.day - count + 1),
      end: DateTime(now.year, now.month, now.day),
    );
  }

  Future<void> _load() async {
    final days = _days;
    final end = DateTime(days.end.year, days.end.month, days.end.day + 1);
    final api = widget.queue.api;
    await widget.queue.send();
    try {
      final (report, sales) = await (
        api.fetchReport(days.start, end),
        api.fetchSales(days.start, end),
      ).wait;
      // Another period can be chosen while this one is still loading
      if (!mounted || days != _days) return;
      setState(() {
        _data = (report: report, sales: sales);
        _error = null;
      });
    } on ParallelWaitError<Object?, (AsyncError?, AsyncError?)> catch (e) {
      if (!mounted || days != _days) return;
      final error = (e.errors.$1 ?? e.errors.$2)?.error;
      setState(
        () => _error = error is ApiException
            ? error.message
            : 'Laporan tidak bisa dimuat.',
      );
    }
  }

  void _choose(DateTimeRange days) {
    setState(() {
      _days = days;
      _data = null;
      _error = null;
    });
    _load();
  }

  Future<void> _pickDays() async {
    final today = _lastDays(1).end;
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: _days,
      firstDate: DateTime(2020),
      lastDate: today,
    );
    if (picked != null) _choose(picked);
  }

  Future<void> _open(Sale sale) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ReceiptPage(queue: widget.queue, sale: sale),
      ),
    );
    if (mounted) _load();
  }

  Future<void> _editShopName() async {
    final current = await loadShopName();
    if (mounted) await askShopName(context, current: current);
  }

  Future<void> _setServer() async {
    if (await askServer(context, widget.queue) && mounted) _choose(_days);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: BackBar(
        title: const Text('Laporan'),
        actions: [
          IconButton(
            onPressed: _editShopName,
            icon: const Icon(Icons.storefront_outlined),
            tooltip: 'Nama toko di struk',
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: _setServer,
            icon: const Icon(Icons.cloud_outlined),
            tooltip: 'Server toko',
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListenableBuilder(
            listenable: widget.queue,
            builder: (context, _) => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                _periods(),
                ..._summary(),
                ..._lowStock(),
                ..._salesList(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _periods() {
    final format = MaterialLocalizations.of(context);
    final today = _lastDays(1);
    final week = _lastDays(7);
    final custom = _days != today && _days != week;
    final start = format.formatShortDate(_days.start);
    final end = format.formatShortDate(_days.end);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(
        spacing: 8,
        children: [
          ChoiceChip(
            label: const Text('Hari ini'),
            selected: _days == today,
            onSelected: (_) => _choose(today),
          ),
          ChoiceChip(
            label: const Text('7 hari'),
            selected: _days == week,
            onSelected: (_) => _choose(week),
          ),
          ChoiceChip(
            label: Text(
              !custom
                  ? 'Pilih tanggal'
                  : start == end
                  ? start
                  : '$start sampai $end',
            ),
            selected: custom,
            onSelected: (_) => _pickDays(),
          ),
        ],
      ),
    );
  }

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleLarge),
    ),
  );

  Widget _line(String text) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
    child: Text(text),
  );

  List<Widget> _summary() {
    if (_error case final error?) {
      return [
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(
                '$error Laporan membutuhkan koneksi ke server.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(onPressed: _load, child: const Text('Coba lagi')),
            ],
          ),
        ),
      ];
    }
    final data = _data;
    if (data == null) {
      return const [
        Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    final report = data.report;
    final waiting = widget.queue.waiting;
    final theme = Theme.of(context);
    return [
      Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(32),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(header: true, child: const Text('Omzet')),
            Amount(
              formatRupiah(report.revenue),
              style: theme.textTheme.displayMedium,
            ),
            const SizedBox(height: 4),
            Text(
              '${report.saleCount} transaksi, tidak termasuk yang dibatalkan.',
            ),
            if (waiting > 0)
              Text(
                '$waiting transaksi di HP ini belum terkirim dan belum dihitung.',
              ),
          ],
        ),
      ),
      if (report.bestSellers.isNotEmpty) ...[
        _heading('Paling laku'),
        for (final item in report.bestSellers)
          _bestSeller(
            item,
            most: report.bestSellers.map((item) => item.quantity).reduce(max),
          ),
      ],
    ];
  }

  Widget _bestSeller(({String name, int quantity}) item, {required int most}) {
    // The report only has names; a product that was deleted has no color
    final product = widget.products
        .where((product) => product.name == item.name)
        .firstOrNull;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 20, 6),
      child: MergeSemantics(
        child: Row(
          children: [
            ProductImage(
              name: item.name,
              url: product == null ? null : widget.queue.api.photoOf(product),
              size: 44,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: FractionallySizedBox(
                      alignment: AlignmentDirectional.centerStart,
                      widthFactor: item.quantity / most,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: productColor(context, product?.id ?? 0),
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    child: Text(item.name),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${item.quantity}',
              semanticsLabel: '${item.quantity} terjual',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(List<Widget> children) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    ),
  );

  List<Widget> _lowStock() {
    final low = [
      for (final product in widget.products)
        if (widget.queue.stockOf(product) case final stock?
            when stock <= Product.lowStock)
          (product: product, stock: stock),
    ]..sort((a, b) => a.stock.compareTo(b.stock));
    if (low.isEmpty) return const [];
    final theme = Theme.of(context);
    return [
      _heading('Stok menipis'),
      _card([
        for (final (:product, :stock) in low)
          ListTile(
            leading: ProductImage(
              name: product.name,
              url: widget.queue.api.photoOf(product),
              size: 40,
            ),
            title: Text(product.name),
            trailing: Text(
              stock > 0 ? 'sisa $stock' : 'habis',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
      ]),
    ];
  }

  List<Widget> _salesList() {
    final pending = widget.queue.pending;
    final sales = [
      for (final sale in _data?.sales ?? const <Sale>[])
        if (widget.queue.find(sale.code) == null) sale,
    ];
    if (_data == null && pending.isEmpty) return const [];
    return [
      _heading('Transaksi'),
      if (pending.isEmpty && sales.isEmpty)
        _line('Belum ada transaksi pada periode ini.')
      else
        _card([
          for (final item in pending)
            _tile(item.sale, note: pendingLabel(item)),
          for (final sale in sales) _tile(sale),
        ]),
      if (_data?.sales.length == ShopApi.maxSales)
        _line('Hanya ${ShopApi.maxSales} transaksi terbaru yang ditampilkan.'),
    ];
  }

  Widget _tile(Sale sale, {String? note}) {
    return ListTile(
      onTap: () => _open(sale),
      title: Text(
        formatRupiah(sale.total),
        style: Theme.of(context).textTheme.titleMedium,
      ),
      subtitle: Text(
        [
          formatSaleTime(context, sale.time),
          sale.items.map((i) => '${i.quantity} ${i.name}').join(', '),
          ?note,
        ].join('\n'),
      ),
      trailing: sale.cancelled ? const Text('Dibatalkan') : null,
    );
  }
}
