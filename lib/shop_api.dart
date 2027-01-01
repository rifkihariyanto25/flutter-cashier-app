import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'cart.dart';
import 'product.dart';
import 'sale.dart';

/// A failure with a message that can be shown to the user.
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.productsChanged = false,
    this.uncertain = false,
  });

  final String message;

  /// The products on screen are out of date and must be loaded again.
  final bool productsChanged;

  /// The server may have handled the request even though no answer arrived.
  final bool uncertain;
}

class ShopApi {
  ShopApi({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      baseUrl = baseUrl ?? _defaultBaseUrl();

  final http.Client _client;
  final String baseUrl;

  static String _defaultBaseUrl() {
    const fromBuild = String.fromEnvironment('API_URL');
    if (fromBuild.isNotEmpty) return fromBuild;
    // The Android emulator reaches the host computer through 10.0.2.2.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://localhost:8000';
  }

  String imageUrl(String path) => '$baseUrl/storage/$path';

  Future<List<Product>> fetchProducts() => _send(
    _client.get(_uri('product'), headers: _headers),
    (data) => [
      for (final item in data as List)
        Product.fromJson(item as Map<String, dynamic>),
    ],
  );

  Future<List<Sale>> fetchSales() => _send(
    _client.get(_uri('sales'), headers: _headers),
    (data) => [
      for (final item in data as List)
        Sale.fromJson(item as Map<String, dynamic>),
    ],
  );

  Future<Sale> recordSale(Cart cart, num paid) => _send(
    _client.post(
      _uri('sales'),
      headers: _headers,
      body: jsonEncode({
        'kode': cart.code,
        'dibayar': paid,
        'items': [
          for (final line in cart.lines)
            {
              'product_id': line.product.id,
              'harga': line.product.price,
              'jumlah': line.quantity,
            },
        ],
      }),
    ),
    _sale,
  );

  Future<Sale> cancelSale(Sale sale) => _send(
    _client.post(_uri('sales/${sale.code}/cancel'), headers: _headers),
    _sale,
  );

  static const _headers = {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  Uri _uri(String path) => Uri.parse('$baseUrl/api/$path');

  static Sale _sale(Object? data) =>
      Sale.fromJson(data as Map<String, dynamic>);

  Future<T> _send<T>(
    Future<http.Response> request,
    T Function(Object? data) parse,
  ) async {
    final http.Response response;
    try {
      response = await request.timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw ApiException(
        'Server di $baseUrl terlalu lama merespons.',
        uncertain: true,
      );
    } on Exception {
      throw ApiException('Tidak dapat terhubung ke $baseUrl.', uncertain: true);
    }

    final Map<String, dynamic> body;
    try {
      body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      if (response.statusCode < 300) return parse(body['data']);
    } catch (_) {
      throw ApiException(
        response.statusCode < 300
            ? 'Format data dari server tidak dikenali.'
            : 'Server mengembalikan kode ${response.statusCode}.',
        uncertain: true,
      );
    }

    // 409 and 422 carry a message written for the cashier
    final explained = response.statusCode == 409 || response.statusCode == 422;
    throw ApiException(
      explained && body['message'] is String
          ? body['message'] as String
          : 'Server mengembalikan kode ${response.statusCode}.',
      productsChanged: response.statusCode == 409,
      uncertain: response.statusCode >= 500,
    );
  }
}
