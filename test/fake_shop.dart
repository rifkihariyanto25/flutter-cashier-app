import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:laci/sale_queue.dart';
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

  bool offline = false;

  /// Required on every request when it is not empty.
  String password = '';

  /// Handles the next sale but loses the answer.
  bool loseAnswer = false;

  /// Refuses every sale with this message.
  String? refusal;

  /// Runs while the server is handling a sale.
  void Function()? duringSale;

  ShopApi get api =>
      ShopApi(baseUrl: 'http://test', client: MockClient(_handle));

  /// Opens the app's queue from what is saved on the device.
  Future<SaleQueue> openQueue() => SaleQueue.open(api);

  Future<http.Response> _handle(http.Request request) async {
    if (offline) throw http.ClientException('no connection');
    final auth = 'Basic ${base64Encode(utf8.encode('laci:$password'))}';
    if (password.isNotEmpty && request.headers['Authorization'] != auth) {
      return http.Response('{"message":"Kata sandi toko salah."}', 401);
    }
    final path = request.url.path;
    if (path == '/api/product') return _json(products);
    if (path.endsWith('/cancel')) {
      final sale = sales.firstWhere((s) => path.contains(s['kode'] as String));
      sale['dibatalkan_pada'] = '2026-12-31T05:00:00.000000Z';
      return _json(sale);
    }
    if (request.method == 'GET') {
      final from = DateTime.parse(request.url.queryParameters['dari']!);
      final until = DateTime.parse(request.url.queryParameters['sampai']!);
      final found = sales.where((sale) {
        final time = DateTime.parse(sale['waktu'] as String);
        return !time.isBefore(from) && time.isBefore(until);
      }).toList();
      return _json(path == '/api/report' ? _report(found) : found);
    }

    final body = jsonDecode(request.body) as Map<String, dynamic>;
    requests.add(body);
    if (refusal case final message?) {
      return http.Response(jsonEncode({'message': message}), 422);
    }
    final known = sales.where((s) => s['kode'] == body['kode']);
    if (known.isEmpty) sales.insert(0, _sale(body));
    duringSale?.call();
    if (loseAnswer) {
      loseAnswer = false;
      throw http.ClientException('connection closed');
    }
    return _json(sales.firstWhere((s) => s['kode'] == body['kode']), 201);
  }

  Map<String, dynamic> _report(List<Map<String, dynamic>> found) {
    final valid = found.where((s) => s['dibatalkan_pada'] == null);
    return {
      'omzet': valid.fold<num>(0, (sum, s) => sum + (s['total'] as num)),
      'transaksi': valid.length,
      'terlaris': [
        for (final sale in valid)
          for (final item in sale['items'] as List)
            {'nama': item['nama'], 'jumlah': item['jumlah']},
      ],
    };
  }

  Map<String, dynamic> _sale(Map<String, dynamic> body) {
    final items = (body['items'] as List).cast<Map<String, dynamic>>();
    for (final item in items) {
      final product = products.firstWhere((p) => p['id'] == item['product_id']);
      if (product['stok'] case final int stock) {
        product['stok'] = stock - (item['jumlah'] as int);
      }
    }
    final total = items.fold<num>(
      0,
      (sum, i) => sum + (i['harga'] as num) * (i['jumlah'] as int),
    );
    return {
      'kode': body['kode'],
      'total': total,
      'dibayar': body['dibayar'],
      'dibatalkan_pada': null,
      'waktu': body['waktu'],
      'items': items,
    };
  }

  static http.Response _json(Object data, [int status = 200]) =>
      http.Response(jsonEncode({'success': true, 'data': data}), status);
}
