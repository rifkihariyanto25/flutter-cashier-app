import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'product_image.dart';
import 'rupiah.dart';
import 'sale.dart';
import 'sale_queue.dart';
import 'shop_api.dart';
import 'shop_name.dart';
import 'theme.dart';

String formatSaleTime(BuildContext context, DateTime time) {
  final format = MaterialLocalizations.of(context);
  return '${format.formatShortDate(time)}, '
      '${format.formatTimeOfDay(TimeOfDay.fromDateTime(time), alwaysUse24HourFormat: true)}';
}

/// The receipt as a chat message. [time] is already formatted.
String receiptText(Sale sale, {required String time, String shopName = ''}) => [
  if (shopName.isNotEmpty) '*$shopName*',
  time,
  '',
  for (final item in sale.items) ...[
    item.name,
    '${item.quantity} x ${formatRupiah(item.price)} = '
        '${formatRupiah(item.price * item.quantity)}',
  ],
  '',
  '*Total ${formatRupiah(sale.total)}*',
  'Uang diterima ${formatRupiah(sale.paid)}',
  'Kembalian ${formatRupiah(sale.change)}',
  '',
  'Terima kasih.',
].join('\n');

/// The colors of the rupiah notes. Coins have none.
const _noteColors = {
  100000: Color(0xFFBF2F3A),
  50000: Color(0xFF2A66A8),
  20000: Color(0xFF2C774A),
  10000: Color(0xFF77499F),
  5000: Color(0xFF8F5420),
  2000: Color(0xFF5E6670),
  1000: Color(0xFF5F6C1B),
};

String pendingLabel(PendingSale pending) => switch (pending.rejection) {
  final reason? => 'Ditolak server: $reason',
  null => 'Tersimpan di HP, belum terkirim ke server.',
};

class ReceiptPage extends StatefulWidget {
  const ReceiptPage({
    super.key,
    required this.queue,
    required this.sale,
    this.isNew = false,
  });

  final SaleQueue queue;
  final Sale sale;
  final bool isNew;

  @override
  State<ReceiptPage> createState() => _ReceiptPageState();
}

class _ReceiptPageState extends State<ReceiptPage> {
  late Sale _sale = widget.sale;
  bool _sending = false;

  Future<void> _share() async {
    final shopName =
        await loadShopName() ?? (mounted ? await askShopName(context) : null);
    if (shopName == null || !mounted) return;
    final text = receiptText(
      _sale,
      time: formatSaleTime(context, _sale.time),
      shopName: shopName,
    );
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      // Not queryParameters: WhatsApp shows its "+" for spaces as plus signs
      opened = await launchUrl(
        Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}'),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      // Reported below, the same as when nothing could open it
    }
    if (!opened) {
      messenger.showSnackBar(
        const SnackBar(content: Text('WhatsApp tidak bisa dibuka.')),
      );
    }
  }

  Future<void> _cancel() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Batalkan transaksi ini?'),
        content: const Text(
          'Stoknya dikembalikan. Transaksi tetap terlihat sebagai dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Tidak'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ya, batalkan'),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    setState(() => _sending = true);
    try {
      final sale = await widget.queue.cancel(_sale);
      if (mounted) setState(() => _sale = sale);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is ApiException ? e.message : 'Pembatalan gagal disimpan.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: colors.primaryContainer,
      appBar: BackBar(
        title: Text(widget.isNew ? 'Transaksi tersimpan' : 'Detail transaksi'),
      ),
      body: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    child: _change(context),
                  ),
                  Expanded(child: _details(context)),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: widget.isNew
          ? ColoredBox(
              color: colors.surface,
              child: SafeArea(
                minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: FilledButton(
                  onPressed: _sending ? null : () => Navigator.pop(context),
                  child: const Text('Transaksi baru'),
                ),
              ),
            )
          : null,
    );
  }

  Widget _change(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_sale.cancelled)
          Text(
            'Transaksi dibatalkan',
            style: theme.textTheme.headlineMedium?.copyWith(
              color: theme.colorScheme.error,
            ),
          )
        else ...[
          const Text('Kembalian'),
          Amount(
            formatRupiah(_sale.change),
            style: theme.textTheme.displayLarge,
          ),
          if (widget.isNew && _sale.change > 0) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final note in notesFor(_sale.change))
                  _note(context, note.value, note.count),
              ],
            ),
          ],
        ],
        const SizedBox(height: 12),
        Text(formatSaleTime(context, _sale.time)),
        ListenableBuilder(
          listenable: widget.queue,
          builder: (context, _) {
            final pending = widget.queue.find(_sale.code);
            if (pending == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(pendingLabel(pending)),
            );
          },
        ),
      ],
    );
  }

  Widget _note(BuildContext context, int value, int count) {
    final theme = Theme.of(context);
    final color = _noteColors[value];
    final kind = color == null ? 'keping' : 'lembar';
    return Semantics(
      label: '$count $kind ${formatRupiah(value)}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
        decoration: ShapeDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          shape: const StadiumBorder(),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: ShapeDecoration(
                  color: color ?? const Color(0xFFD3D8DD),
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  '${count}x',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: color == null
                        ? const Color(0xFF12231A)
                        : Colors.white,
                  ),
                ),
              ),
              Text(
                formatRupiah(value).substring(2),
                style: theme.textTheme.titleMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _details(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final item in _sale.items)
            _Row(
              '${item.name}\n${item.quantity} x ${formatRupiah(item.price)}',
              formatRupiah(item.price * item.quantity),
              leading: Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: productColor(context, item.productId ?? 0),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: ProductImage(name: item.name, size: 36),
              ),
            ),
          const Divider(height: 24),
          _Row(
            'Total',
            formatRupiah(_sale.total),
            style: theme.textTheme.titleLarge,
          ),
          _Row('Uang diterima', formatRupiah(_sale.paid)),
          if (!_sale.cancelled) ...[
            const Spacer(),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _sending ? null : _share,
              style: FilledButton.styleFrom(
                backgroundColor: colors.surfaceContainerHigh,
                foregroundColor: colors.onSurface,
                minimumSize: const Size(64, 54),
                textStyle: theme.textTheme.titleMedium,
              ),
              child: const Text(
                'Kirim struk lewat WhatsApp',
                textAlign: TextAlign.center,
              ),
            ),
            TextButton(
              onPressed: _sending ? null : _cancel,
              style: TextButton.styleFrom(
                foregroundColor: colors.error,
                minimumSize: const Size(64, 48),
              ),
              child: Text(_sending ? 'Membatalkan...' : 'Batalkan transaksi'),
            ),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.leading, this.style});

  final String label;
  final String value;
  final Widget? leading;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          if (leading case final leading?) ...[
            leading,
            const SizedBox(width: 12),
          ],
          Expanded(flex: 3, child: Text(label, style: style)),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Text(value, textAlign: TextAlign.end, style: style),
          ),
        ],
      ),
    );
  }
}
