import 'package:material_ui/material_ui.dart';

import 'receipt_page.dart';
import 'rupiah.dart';
import 'sale.dart';
import 'shop_api.dart';

class SalesPage extends StatefulWidget {
  const SalesPage({super.key, required this.api});

  final ShopApi api;

  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
  late Future<List<Sale>> _sales = widget.api.fetchSales();

  void _reload() => setState(() {
    _sales = widget.api.fetchSales();
  });

  Future<void> _open(Sale sale) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ReceiptPage(api: widget.api, sale: sale),
      ),
    );
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Transaksi terbaru')),
      body: SafeArea(
        child: FutureBuilder(
          future: _sales,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.error case final error?) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        error is ApiException
                            ? error.message
                            : 'Transaksi tidak bisa dimuat.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _reload,
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              );
            }
            final sales = snapshot.requireData;
            if (sales.isEmpty) {
              return const Center(child: Text('Belum ada transaksi.'));
            }
            return ListView.separated(
              itemCount: sales.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final sale = sales[index];
                return ListTile(
                  onTap: () => _open(sale),
                  title: Text(formatRupiah(sale.total)),
                  subtitle: Text(
                    '${formatSaleTime(context, sale.time)}\n'
                    '${sale.items.map((i) => '${i.quantity} ${i.name}').join(', ')}',
                  ),
                  isThreeLine: true,
                  trailing: sale.cancelled ? const Text('Dibatalkan') : null,
                );
              },
            );
          },
        ),
      ),
    );
  }
}
