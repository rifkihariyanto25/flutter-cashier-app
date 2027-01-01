/// Formats a price as rupiah, for example 75000 becomes "Rp75.000".
String formatRupiah(num price) {
  final parts = price.toStringAsFixed(2).split('.');
  final whole = parts[0].replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (match) => '${match[1]}.',
  );
  return parts[1] == '00' ? 'Rp$whole' : 'Rp$whole,${parts[1]}';
}

/// The fewest notes and coins that make up [amount], largest first. Anything
/// below Rp100 is left out.
List<({int value, int count})> notesFor(num amount) {
  var left = amount.floor();
  final notes = <({int value, int count})>[];
  for (final value in const [
    100000,
    50000,
    20000,
    10000,
    5000,
    2000,
    1000,
    500,
    200,
    100,
  ]) {
    if (left ~/ value case final count when count > 0) {
      notes.add((value: value, count: count));
      left %= value;
    }
  }
  return notes;
}
