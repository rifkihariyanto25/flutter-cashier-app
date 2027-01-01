/// What was sold in a period, without cancelled sales.
class Report {
  const Report({
    required this.revenue,
    required this.saleCount,
    required this.bestSellers,
  });

  factory Report.fromJson(Map<String, dynamic> json) => Report(
    revenue: num.parse(json['omzet'].toString()),
    saleCount: json['transaksi'] as int,
    bestSellers: [
      for (final item
          in (json['terlaris'] as List).cast<Map<String, dynamic>>())
        (name: item['nama'] as String, quantity: item['jumlah'] as int),
    ],
  );

  final num revenue;
  final int saleCount;
  final List<({String name, int quantity})> bestSellers;
}
