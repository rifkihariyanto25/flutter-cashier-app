import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'product.dart';
import 'report.dart';
import 'sale.dart';

/// A failure with a message that can be shown to the user.
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.rejected = false,
    this.unreachable = false,
  });

  final String message;

  /// The server understood the request and refused it, so trying again is
  /// pointless. Any other failure may be temporary.
  final bool rejected;

  /// No answer arrived. The server may still have handled the request.
  final bool unreachable;
}

class ShopApi {
  ShopApi({http.Client? client, String? baseUrl, this.password = ''})
    : _client = client ?? http.Client(),
      baseUrl = baseUrl ?? _defaultBaseUrl();

  final http.Client _client;
  String baseUrl;

  /// Empty when the server has none.
  String password;

  /// The same connection to another server.
  ShopApi at(String baseUrl, String password) =>
      ShopApi(client: _client, baseUrl: baseUrl, password: password);

  static String _defaultBaseUrl() {
    const fromBuild = String.fromEnvironment('API_URL');
    if (fromBuild.isNotEmpty) return fromBuild;
    // An installed app has to be told where its shop is
    if (!kIsWeb && kReleaseMode) return '';
    // The Android emulator reaches the host computer through 10.0.2.2.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://localhost:8000';
  }

  /// Null when the shop has no photo of this product.
  String? photoOf(Product product) => switch (product.imagePath) {
    final path? => '$baseUrl/storage/$path',
    null => null,
  };

  Future<List<Product>> fetchProducts() => _send(
    _client.get(_uri('product'), headers: _headers),
    (data) => [
      for (final item in data as List)
        Product.fromJson(item as Map<String, dynamic>),
    ],
  );

  /// The most sales that the server returns for one period.
  static const maxSales = 200;

  Future<List<Sale>> fetchSales(DateTime from, DateTime until) => _send(
    _client.get(_uri('sales', _period(from, until)), headers: _headers),
    (data) => [
      for (final item in data as List)
        Sale.fromJson(item as Map<String, dynamic>),
    ],
  );

  Future<Report> fetchReport(DateTime from, DateTime until) => _send(
    _client.get(_uri('report', _period(from, until)), headers: _headers),
    (data) => Report.fromJson(data as Map<String, dynamic>),
  );

  static Map<String, String> _period(DateTime from, DateTime until) => {
    'dari': from.toUtc().toIso8601String(),
    'sampai': until.toUtc().toIso8601String(),
  };

  Future<Sale> recordSale(Sale sale) => _send(
    _client.post(_uri('sales'), headers: _headers, body: jsonEncode(sale)),
    _sale,
  );

  Future<Sale> cancelSale(String code) =>
      _send(_client.post(_uri('sales/$code/cancel'), headers: _headers), _sale);

  Map<String, String> get _headers => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    if (password.isNotEmpty)
      'Authorization': 'Basic ${base64Encode(utf8.encode('laci:$password'))}',
  };

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$baseUrl/api/$path').replace(queryParameters: query);

  static Sale _sale(Object? data) =>
      Sale.fromJson(data as Map<String, dynamic>);

  Future<T> _send<T>(
    Future<http.Response> request,
    T Function(Object? data) parse,
  ) async {
    if (baseUrl.isEmpty) {
      request.ignore();
      throw const ApiException('Alamat server belum diatur.');
    }
    final http.Response response;
    try {
      response = await request.timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw ApiException(
        'Server di $baseUrl terlalu lama merespons.',
        unreachable: true,
      );
    } on Exception {
      throw ApiException(
        'Tidak dapat terhubung ke $baseUrl.',
        unreachable: true,
      );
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
      );
    }

    // These carry a message written for the cashier
    final told = const [401, 422, 429].contains(response.statusCode);
    throw ApiException(
      told && body['message'] is String
          ? body['message'] as String
          : 'Server mengembalikan kode ${response.statusCode}.',
      rejected: response.statusCode == 422,
    );
  }
}
