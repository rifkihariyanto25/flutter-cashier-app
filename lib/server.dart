import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sale_queue.dart';
import 'shop_api.dart';

const _addressKey = 'server_address';
const _passwordKey = 'server_password';

/// Points [api] to the server that was set on this device, if any.
Future<void> loadServer(ShopApi api) async {
  final storage = SharedPreferencesAsync();
  final address = await storage.getString(_addressKey);
  if (address == null) return;
  api
    ..baseUrl = address
    ..password = await storage.getString(_passwordKey) ?? '';
}

/// What people type, as a full address. Null when it cannot be one.
String? serverAddress(String text) {
  var address = text.trim();
  if (!address.contains('://')) {
    // A shop's own network has no certificate, a website does
    final local = RegExp(r'^(localhost|[\d.]+)(:|/|$)').hasMatch(address);
    address = '${local ? 'http' : 'https'}://$address';
  }
  final uri = Uri.tryParse(address);
  if (uri == null || uri.host.isEmpty || uri.userInfo.isNotEmpty) return null;
  if (uri.scheme != 'http' && uri.scheme != 'https') return null;
  return address.replaceFirst(RegExp(r'/+$'), '');
}

/// Asks for the server and tries it. Returns true when it was changed.
Future<bool> askServer(BuildContext context, SaleQueue queue) async =>
    await showDialog<bool>(
      context: context,
      builder: (_) => _ServerDialog(queue: queue),
    ) ??
    false;

class _ServerDialog extends StatefulWidget {
  const _ServerDialog({required this.queue});

  final SaleQueue queue;

  @override
  State<_ServerDialog> createState() => _ServerDialogState();
}

class _ServerDialogState extends State<_ServerDialog> {
  late final _address = TextEditingController(text: widget.queue.api.baseUrl);
  late final _password = TextEditingController(text: widget.queue.api.password);
  bool _trying = false;
  String? _error;

  @override
  void dispose() {
    _address.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final address = serverAddress(_address.text);
    if (address == null) {
      setState(() => _error = 'Alamat ini tidak dikenali.');
      return;
    }
    setState(() {
      _trying = true;
      _error = null;
    });
    final password = _password.text;
    try {
      await widget.queue.api.at(address, password).fetchProducts();
      final storage = SharedPreferencesAsync();
      await storage.setString(_passwordKey, password);
      await storage.setString(_addressKey, address);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _trying = false;
        _error = e is ApiException ? e.message : 'Gagal disimpan di HP.';
      });
      return;
    }
    widget.queue.api
      ..baseUrl = address
      ..password = password;
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final waiting = widget.queue.waiting;
    return AlertDialog(
      scrollable: true,
      title: const Text('Server toko'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _address,
            enabled: !_trying,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'Alamat',
              hintText: 'toko.contoh.com',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _password,
            enabled: !_trying,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Kata sandi toko',
              helperText: 'Kosongkan bila tidak ada',
            ),
          ),
          if (waiting > 0)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                '$waiting transaksi yang belum terkirim akan dikirim ke '
                'server ini.',
              ),
            ),
          if (_error case final error?)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _trying ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: _trying ? null : _save,
          child: Text(_trying ? 'Mencoba...' : 'Simpan'),
        ),
      ],
    );
  }
}
