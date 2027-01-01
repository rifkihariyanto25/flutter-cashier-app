import 'package:material_ui/material_ui.dart';

import 'cart.dart';
import 'quantity_stepper.dart';
import 'receipt_page.dart';
import 'rupiah.dart';
import 'sale.dart';
import 'sale_queue.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key, required this.queue, required this.cart});

  final SaleQueue queue;
  final Cart cart;

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _paid = TextEditingController();
  bool _saving = false;
  String? _error;

  /// Set by the "exact amount" button, which also works for prices with cents.
  bool _exact = false;

  @override
  void dispose() {
    _paid.dispose();
    super.dispose();
  }

  num get _amount => _exact
      ? widget.cart.total
      : int.tryParse(_paid.text.replaceAll('.', '')) ?? 0;

  void _setPaid(int amount) => setState(() {
    _exact = false;
    _paid.text = formatRupiah(amount).substring(2);
  });

  bool _exceedsStock(CartLine line) {
    final stock = widget.queue.stockOf(line.product);
    return stock != null && line.quantity > stock;
  }

  Future<void> _finish() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final sale = Sale(
      code: newSaleCode(),
      total: widget.cart.total,
      paid: _amount,
      time: DateTime.now(),
      cancelled: false,
      items: [
        for (final line in widget.cart.lines)
          SaleItem(
            productId: line.product.id,
            name: line.product.name,
            price: line.product.price,
            quantity: line.quantity,
          ),
      ],
    );
    try {
      await widget.queue.add(sale);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Transaksi gagal disimpan di HP. Coba lagi.';
      });
      return;
    }
    widget.cart.clear();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (_) =>
            ReceiptPage(queue: widget.queue, sale: sale, isNew: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(title: const Text('Pembayaran')),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: widget.cart,
            builder: (context, _) {
              final cart = widget.cart;
              if (cart.isEmpty) {
                return const Center(child: Text('Keranjang kosong.'));
              }
              final change = _amount - cart.total;
              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final line in cart.lines)
                      AbsorbPointer(
                        absorbing: _saving,
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(line.product.name),
                          subtitle: Text(
                            _exceedsStock(line)
                                ? '${formatRupiah(line.subtotal)}. Melebihi '
                                      'stok tercatat '
                                      '(${widget.queue.stockOf(line.product)}).'
                                : formatRupiah(line.subtotal),
                            style: _exceedsStock(line)
                                ? TextStyle(color: theme.colorScheme.error)
                                : null,
                          ),
                          trailing: QuantityStepper(
                            cart: cart,
                            product: line.product,
                          ),
                        ),
                      ),
                    const Divider(height: 32),
                    Text(
                      'Total ${formatRupiah(cart.total)}',
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _paid,
                      enabled: !_saving,
                      onChanged: (_) => setState(() => _exact = false),
                      keyboardType: TextInputType.number,
                      inputFormatters: const [ThousandsFormatter()],
                      decoration: const InputDecoration(
                        labelText: 'Uang diterima',
                        prefixText: 'Rp',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Uang pas'),
                          selected: _exact,
                          onSelected: _saving
                              ? null
                              : (_) => setState(() {
                                  _exact = true;
                                  _paid.clear();
                                }),
                        ),
                        for (final amount in const [20000, 50000, 100000])
                          if (amount > cart.total)
                            ActionChip(
                              label: Text(formatRupiah(amount)),
                              onPressed: _saving
                                  ? null
                                  : () => _setPaid(amount),
                            ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_exact || _paid.text.isNotEmpty)
                      Text(
                        change < 0
                            ? 'Kurang ${formatRupiah(-change)}'
                            : 'Kembalian ${formatRupiah(change)}',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: change < 0 ? theme.colorScheme.error : null,
                        ),
                      ),
                    if (_error case final error?)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            error,
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                        ),
                      ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _saving || change < 0 ? null : _finish,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.all(16),
                      ),
                      child: Text(_saving ? 'Menyimpan...' : 'Selesaikan'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
