import 'package:material_ui/material_ui.dart';

import 'rupiah.dart';
import 'sale.dart';
import 'sale_queue.dart';
import 'shop_api.dart';

String formatSaleTime(BuildContext context, DateTime time) {
  final format = MaterialLocalizations.of(context);
  return '${format.formatShortDate(time)}, '
      '${format.formatTimeOfDay(TimeOfDay.fromDateTime(time), alwaysUse24HourFormat: true)}';
}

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
    final theme = Theme.of(context);
    final text = theme.textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isNew ? 'Transaksi tersimpan' : 'Detail transaksi'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_sale.cancelled)
                Text(
                  'Transaksi dibatalkan',
                  style: text.headlineSmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                )
              else ...[
                Text('Kembalian', style: text.titleMedium),
                Text(formatRupiah(_sale.change), style: text.displaySmall),
              ],
              const SizedBox(height: 8),
              Text(formatSaleTime(context, _sale.time)),
              ListenableBuilder(
                listenable: widget.queue,
                builder: (context, _) {
                  final pending = widget.queue.find(_sale.code);
                  if (pending == null) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(pendingLabel(pending)),
                  );
                },
              ),
              const Divider(height: 32),
              for (final item in _sale.items)
                _Row(
                  '${item.name}\n${item.quantity} x ${formatRupiah(item.price)}',
                  formatRupiah(item.price * item.quantity),
                ),
              const Divider(height: 32),
              _Row('Total', formatRupiah(_sale.total)),
              _Row('Uang diterima', formatRupiah(_sale.paid)),
              const SizedBox(height: 24),
              if (widget.isNew)
                FilledButton(
                  onPressed: _sending ? null : () => Navigator.pop(context),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                  ),
                  child: const Text('Transaksi baru'),
                ),
              if (!_sale.cancelled)
                TextButton(
                  onPressed: _sending ? null : _cancel,
                  child: Text(
                    _sending ? 'Membatalkan...' : 'Batalkan transaksi',
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 16),
          Flexible(child: Text(value, textAlign: TextAlign.end)),
        ],
      ),
    );
  }
}
