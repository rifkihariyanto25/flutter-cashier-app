import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _key = 'shop_name';

/// Null when it was never asked, empty when the cashier left it out.
Future<String?> loadShopName() => SharedPreferencesAsync().getString(_key);

/// Asks for the name on receipts. Returns null when the dialog is dismissed.
Future<String?> askShopName(BuildContext context, {String? current}) async {
  final name = await showDialog<String>(
    context: context,
    builder: (_) => _ShopNameDialog(current: current ?? ''),
  );
  if (name != null) await SharedPreferencesAsync().setString(_key, name);
  return name;
}

class _ShopNameDialog extends StatefulWidget {
  const _ShopNameDialog({required this.current});

  final String current;

  @override
  State<_ShopNameDialog> createState() => _ShopNameDialogState();
}

class _ShopNameDialogState extends State<_ShopNameDialog> {
  late final _name = TextEditingController(text: widget.current);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Nama toko di struk'),
      content: TextField(
        controller: _name,
        autofocus: true,
        maxLength: 50,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          labelText: 'Nama toko',
          helperText: 'Boleh dikosongkan',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _name.text.trim()),
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
