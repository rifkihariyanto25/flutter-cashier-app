import 'package:flutter/services.dart';

/// Formats a price as rupiah, for example 75000 becomes "Rp75.000".
String formatRupiah(num price) {
  final parts = price.toStringAsFixed(2).split('.');
  final whole = parts[0].replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (match) => '${match[1]}.',
  );
  return parts[1] == '00' ? 'Rp$whole' : 'Rp$whole,${parts[1]}';
}

/// Adds thousands separators while typing, for example 50000 becomes 50.000.
class ThousandsFormatter extends TextInputFormatter {
  const ThousandsFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 12) return oldValue;
    if (digits.isEmpty) return TextEditingValue.empty;
    final text = formatRupiah(int.parse(digits)).substring(2);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
