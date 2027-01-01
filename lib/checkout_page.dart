import 'package:material_ui/material_ui.dart';

import 'cart.dart';
import 'product_image.dart';
import 'quantity_stepper.dart';
import 'receipt_page.dart';
import 'rupiah.dart';
import 'sale.dart';
import 'sale_queue.dart';
import 'theme.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key, required this.queue, required this.cart});

  final SaleQueue queue;
  final Cart cart;

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  /// Digits typed on the keypad.
  String _paid = '';
  bool _saving = false;
  String? _error;

  /// Set by the "exact amount" button, which also works for prices with cents.
  bool _exact = false;

  num get _amount => _exact ? widget.cart.total : int.tryParse(_paid) ?? 0;

  void _setPaid(String digits) => setState(() {
    _exact = false;
    _paid = digits.replaceFirst(RegExp('^0+'), '');
  });

  void _type(String digits) {
    final paid = _exact ? digits : _paid + digits;
    if (paid.length <= 9) _setPaid(paid);
  }

  /// Round amounts a customer is likely to hand over.
  List<int> get _likely => {
    for (final note in [
      5000,
      10000,
      if (widget.cart.total < 20000) 20000,
      50000,
      100000,
    ])
      if ((widget.cart.total / note).ceil() * note case final amount
          when amount > widget.cart.total)
        amount,
  }.take(3).toList();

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

  void _showItems() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListenableBuilder(
          listenable: widget.cart,
          builder: (context, _) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 12, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.cart.isEmpty ? 'Keranjang kosong.' : 'Belanjaan',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                for (final line in widget.cart.lines)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(line.product.name),
                    subtitle: Text(formatRupiah(line.subtotal)),
                    trailing: QuantityStepper(
                      cart: widget.cart,
                      product: line.product,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !_saving,
      child: ListenableBuilder(
        listenable: widget.cart,
        builder: (context, _) {
          final cart = widget.cart;
          if (cart.isEmpty) {
            return Scaffold(
              appBar: BackBar(title: const Text('Bayar')),
              body: const Center(child: Text('Keranjang kosong.')),
            );
          }
          return Scaffold(
            backgroundColor: colors.primaryContainer,
            appBar: BackBar(
              title: const Text('Bayar'),
              actions: [
                TextButton(
                  onPressed: _saving ? null : _showItems,
                  style: TextButton.styleFrom(
                    backgroundColor: colors.surfaceContainerLow,
                    foregroundColor: colors.onSurface,
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                  ),
                  child: Text('${cart.count} barang'),
                ),
              ],
            ),
            body: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _total(context),
                        Expanded(child: _money(context)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            bottomNavigationBar: _panel(context),
          );
        },
      ),
    );
  }

  Widget _total(BuildContext context) {
    final theme = Theme.of(context);
    final over = widget.cart.lines.where(_exceedsStock);
    final first = widget.cart.lines.first.product;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Total belanja'),
                Amount(
                  formatRupiah(widget.cart.total),
                  style: theme.textTheme.displayMedium,
                ),
                for (final line in over)
                  Text(
                    '${line.product.name} melebihi stok tercatat '
                    '(${widget.queue.stockOf(line.product)}).',
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ProductImage(
            name: first.name,
            url: widget.queue.api.photoOf(first),
            size: 72,
          ),
        ],
      ),
    );
  }

  Widget _money(BuildContext context) {
    final theme = Theme.of(context);
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.4;
    final quick = [
      _quick(
        context,
        'Uang pas',
        selected: _exact,
        onPressed: () => setState(() {
          _exact = true;
          _paid = '';
        }),
      ),
      for (final amount in _likely)
        _quick(
          context,
          formatRupiah(amount).substring(2),
          selected: !_exact && _amount == amount,
          onPressed: () => _setPaid('$amount'),
        ),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: _pair(
              const Text('Uang diterima'),
              Amount(
                formatRupiah(_amount),
                style: theme.textTheme.headlineSmall,
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Two in a row when the text is very large, or it would shrink
          for (final row in large ? [quick.take(2), quick.skip(2)] : [quick])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(spacing: 8, children: [...row]),
            ),
          for (final row in const [
            ['1', '2', '3'],
            ['4', '5', '6'],
            ['7', '8', '9'],
            ['000', '0', ''],
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                spacing: 6,
                children: [for (final key in row) _key(context, key)],
              ),
            ),
        ],
      ),
    );
  }

  /// A label and its amount, below each other when the text is very large.
  Widget _pair(Widget label, Widget amount) => SizedBox(
    width: double.infinity,
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        label,
        Semantics(liveRegion: true, child: amount),
      ],
    ),
  );

  Widget _quick(
    BuildContext context,
    String label, {
    required bool selected,
    required VoidCallback onPressed,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Expanded(
      child: Semantics(
        selected: selected,
        child: FilledButton(
          onPressed: _saving ? null : onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: selected
                ? colors.inverseSurface
                : colors.surfaceContainerLow,
            foregroundColor: selected
                ? colors.onInverseSurface
                : colors.onSurface,
            minimumSize: const Size(0, 50),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            textStyle: Theme.of(context).textTheme.labelLarge,
          ),
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
        ),
      ),
    );
  }

  /// A key of the keypad. The empty one removes the last digit.
  Widget _key(BuildContext context, String digits) {
    final theme = Theme.of(context);
    return Expanded(
      child: FilledButton(
        onPressed: _saving
            ? null
            : digits.isNotEmpty
            ? () => _type(digits)
            : () => _setPaid(
                _paid.isEmpty ? '' : _paid.substring(0, _paid.length - 1),
              ),
        style: FilledButton.styleFrom(
          backgroundColor: theme.colorScheme.surfaceContainerLow,
          foregroundColor: theme.colorScheme.onSurface,
          minimumSize: const Size(0, 66),
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          textStyle: theme.textTheme.headlineSmall,
        ),
        child: digits.isEmpty
            ? const Icon(
                Icons.backspace_outlined,
                semanticLabel: 'Hapus satu angka',
              )
            : FittedBox(fit: BoxFit.scaleDown, child: Text(digits)),
      ),
    );
  }

  Widget _panel(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final change = _amount - widget.cart.total;
    final ready = !_saving && change >= 0;
    return ColoredBox(
      color: colors.surface,
      child: SafeArea(
        minimum: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        child: Material(
          color: colors.inverseSurface,
          borderRadius: BorderRadius.circular(40),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: _pair(
                    Text(
                      change < 0 ? 'Kurang' : 'Kembalian',
                      style: TextStyle(color: colors.onInverseSurface),
                    ),
                    Amount(
                      formatRupiah(change.abs()),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: change < 0
                            ? colors.onInverseSurface
                            : colors.inversePrimary,
                      ),
                    ),
                  ),
                ),
                if (_error case final error?)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        error,
                        style: TextStyle(color: colors.onInverseSurface),
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: ready ? _finish : null,
                  style: FilledButton.styleFrom(
                    disabledBackgroundColor: colors.onInverseSurface.withValues(
                      alpha: 0.15,
                    ),
                    disabledForegroundColor: colors.onInverseSurface,
                  ),
                  child: Text(_saving ? 'Menyimpan...' : 'Selesaikan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
