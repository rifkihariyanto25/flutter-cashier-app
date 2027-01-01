import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:laci/shop_api.dart';

/// Answers like laravel-product-api, and remembers what was sent to it.
class FakeShop {
  final products = [
    {
      'id': 1,
      'nama': 'Kopi Arabika',
      'harga': '75000.00',
      'stok': 1,
      'deskripsi': 'Biji kopi 250 g',
      'image_path': null,
    },
    {
      'id': 2,
      'nama': 'Teh Hijau',
      'harga': 12500.5,
      'stok': null,
      'deskripsi': null,
      'image_path': null,
    },
  ];
  final sales = <Map<String, dynamic>>[];
  final requests = <Map<String, dynamic>>[];

  /// Replaces the answer to the next sale.
  http.Response Function()? nextSale;

  /// Records the next sale but loses the answer.
  bool loseAnswer = false;

  ShopApi get api =>
      ShopApi(baseUrl: 'http://test', client: MockClient(_handle));

  Future<http.Response> _handle(http.Request request) async {
    final path = request.url.path;
    if (path == '/api/product') return _json(products);
    if (path.endsWith('/cancel')) {
      final sale = sales.firstWhere((s) => path.contains(s['kode'] as String));
      sale['dibatalkan_pada'] = '2026-12-31T05:00:00.000000Z';
      return _json(sale);
    }
    if (request.method == 'GET') return _json(sales);

    final body = jsonDecode(request.body) as Map<String, dynamic>;
    requests.add(body);
    if (nextSale case final answer?) {
      nextSale = null;
      return answer();
    }
    final known = sales.where((s) => s['kode'] == body['kode']);
    if (known.isEmpty) sales.insert(0, _sale(body));
    if (loseAnswer) {
      loseAnswer = false;
      throw http.ClientException('connection closed');
    }
    return _json(sales.firstWhere((s) => s['kode'] == body['kode']), 201);
  }

  Map<String, dynamic> _sale(Map<String, dynamic> body) {
    final items = [
      for (final item in (body['items'] as List).cast<Map<String, dynamic>>())
        {
          'nama': products.firstWhere(
            (p) => p['id'] == item['product_id'],
          )['nama'],
          'harga': '${item['harga']}',
          'jumlah': item['jumlah'],
        },
    ];
    final total = items.fold<num>(
      0,
      (sum, i) => sum + num.parse(i['harga'] as String) * (i['jumlah'] as int),
    );
    return {
      'kode': body['kode'],
      'total': total,
      'dibayar': body['dibayar'],
      'dibatalkan_pada': null,
      'created_at': '2026-12-31T04:00:00.000000Z',
      'items': items,
    };
  }

  static http.Response _json(Object data, [int status = 200]) =>
      http.Response(jsonEncode({'success': true, 'data': data}), status);
}
