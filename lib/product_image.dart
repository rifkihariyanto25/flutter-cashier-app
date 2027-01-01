import 'package:material_ui/material_ui.dart';

/// Words in product names, by the picture in assets/produk that shows them.
const pictureWords = {
  'air': ['air', 'aqua', 'galon', 'mineral'],
  'apel': ['apel'],
  'ayam': ['ayam', 'daging', 'sosis', 'nugget'],
  'baterai': ['baterai', 'batere'],
  'bawang': ['bawang'],
  'beras': ['beras', 'nasi'],
  'biskuit': ['biskuit', 'kue', 'wafer'],
  'buku': ['buku'],
  'cabai': ['cabai', 'cabe'],
  'cokelat': ['cokelat', 'coklat'],
  'es': ['es'],
  'garam': ['garam', 'gula', 'merica', 'micin', 'penyedap', 'tepung'],
  'gas': ['gas', 'elpiji', 'lpg', 'korek'],
  'ikan': ['ikan'],
  'jeruk': ['jeruk'],
  'jus': ['jus', 'sari'],
  'kacang': ['kacang'],
  'keju': ['keju'],
  'kentang': ['kentang'],
  'kerupuk': ['kerupuk', 'keripik', 'rengginang'],
  'kopi': ['kopi'],
  'lampu': ['lampu'],
  'madu': ['madu'],
  'mentega': ['mentega', 'margarin'],
  'mi': ['mi', 'mie', 'bakso', 'bihun', 'indomie'],
  'permen': ['permen'],
  'pisang': ['pisang'],
  'pulpen': ['pulpen', 'pensil', 'spidol'],
  'roti': ['roti'],
  'sabun': ['sabun', 'detergen', 'deterjen'],
  'sampo': ['sampo', 'shampo', 'shampoo'],
  'sarden': ['sarden', 'kornet'],
  'sayur': ['sayur', 'bayam', 'kangkung', 'sawi'],
  'sikat': ['sikat', 'odol'],
  'soda': ['soda', 'cola', 'fanta', 'sprite'],
  'susu': ['susu'],
  'teh': ['teh'],
  'telur': ['telur', 'telor'],
  'tisu': ['tisu', 'tissue'],
  'tomat': ['tomat'],
  'toples': ['minyak', 'kecap', 'sambal', 'saus', 'selai'],
};

final _pictures = {
  for (final MapEntry(key: picture, value: words) in pictureWords.entries)
    for (final word in words) word: picture,
};

/// The picture for the first word of [name] that has one, or else a box.
String productPicture(String name) {
  final picture = name
      .toLowerCase()
      .split(RegExp('[^a-z]+'))
      .map((word) => _pictures[word])
      .nonNulls
      .firstOrNull;
  return 'assets/produk/${picture ?? 'paket'}.webp';
}

const _pastels = [
  Color(0xFFFFD8B8),
  Color(0xFFFFC9D2),
  Color(0xFFD9F2C4),
  Color(0xFFC6E2FF),
  Color(0xFFE4D8FF),
  Color(0xFFFFE79A),
  Color(0xFFC5F0DC),
  Color(0xFFFBD0F0),
];

/// The background of a product. It keeps its color on every screen.
Color productColor(BuildContext context, int id) {
  final color = _pastels[id % _pastels.length];
  if (Theme.of(context).brightness == Brightness.light) return color;
  return HSLColor.fromColor(color)
      .withSaturation(0.3)
      .withLightness(0.23)
      .toColor();
}

/// The shop's own photo, or a drawing when there is none or it fails to load.
class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.name,
    this.url,
    required this.size,
  });

  final String name;
  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final drawing = Image.asset(
      productPicture(name),
      width: size,
      height: size,
      excludeFromSemantics: true,
    );
    if (url == null) return drawing;
    return ClipRRect(
      borderRadius: BorderRadius.circular(size / 4),
      child: Image.network(
        url!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        errorBuilder: (context, error, stackTrace) => drawing,
      ),
    );
  }
}
