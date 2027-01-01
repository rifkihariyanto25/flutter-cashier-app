import 'package:material_ui/material_ui.dart';

import 'cart.dart';
import 'quantity_stepper.dart';
import 'receipt_page.dart';
import 'rupiah.dart';
import 'shop_api.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({
    super.key,
    required this.api,
    required this.cart,
    required this.onReload,
  });

  final ShopApi api;
  final Cart cart;

  /// Loads the products again and applies their prices to the cart.
  final Future<void> Function() onReload;

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _paid = TextEditingController();
  bool _sending = false;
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

  Future<void> _finish() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final sale = await widget.api.recordSale(widget.cart, _amount);
      widget.cart.clear();
      if (!mounted) return;
      await Navigator.pushReplacement(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ReceiptPage(api: widget.api, sale: sale, isNew: true),
        ),
      );
    } on ApiException catch (e) {
      if (e.productsChanged) await widget.onReload();
      if (!mounted) return;
      setState(() {
        _sending = false;
        if (e.productsChanged) _exact = false;
        _error = e.uncertain
            ? '${e.message} Transaksi belum pasti tersimpan. Tekan Selesaikan '
                  'lagi, transaksi yang sama tidak akan tercatat dua kali.'
            : e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: !_sending,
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
                        absorbing: _sending,
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(line.product.name),
                          subtitle: Text(
                            line.exceedsStock
                                ? '${formatRupiah(line.subtotal)}. Melebihi '
                                      'stok tercatat (${line.product.stock}).'
                                : formatRupiah(line.subtotal),
                            style: line.exceedsStock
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
                      enabled: !_sending,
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
                          onSelected: _sending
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
                              onPressed: _sending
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
                      onPressed: _sending || change < 0 ? null : _finish,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.all(16),
                      ),
                      child: Text(_sending ? 'Menyimpan...' : 'Selesaikan'),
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
