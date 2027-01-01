import 'package:material_ui/material_ui.dart';

import 'receipt_page.dart';
import 'rupiah.dart';
import 'sale.dart';
import 'sale_queue.dart';
import 'shop_api.dart';

class SalesPage extends StatefulWidget {
  const SalesPage({super.key, required this.queue});

  final SaleQueue queue;

  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
  List<Sale>? _sales;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await widget.queue.send();
    try {
      final sales = await widget.queue.api.fetchSales();
      if (!mounted) return;
      setState(() {
        _sales = sales;
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Transaksi terbaru')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListenableBuilder(
            listenable: widget.queue,
            builder: (context, _) => _list(),
          ),
        ),
      ),
    );
  }

  Widget _list() {
    final pending = widget.queue.pending;
    final sent = _sales?.where((s) => widget.queue.find(s.code) == null);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        for (final item in pending) _tile(item.sale, note: pendingLabel(item)),
        if (_error case final error?)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  '$error Transaksi yang sudah terkirim belum bisa ditampilkan.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(onPressed: _load, child: const Text('Coba lagi')),
              ],
            ),
          )
        else if (sent == null)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (sent.isEmpty && pending.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Text('Belum ada transaksi.', textAlign: TextAlign.center),
          ),
        if (_error == null)
          for (final sale in sent ?? const <Sale>[]) _tile(sale),
      ],
    );
  }

  Widget _tile(Sale sale, {String? note}) {
    return ListTile(
      onTap: () => _open(sale),
      title: Text(formatRupiah(sale.total)),
      subtitle: Text(
        [
          formatSaleTime(context, sale.time),
          sale.items.map((i) => '${i.quantity} ${i.name}').join(', '),
          ?note,
        ].join('\n'),
      ),
      trailing: sale.cancelled ? const Text('Dibatalkan') : null,
      shape: Border(
        bottom: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
    );
  }
}
