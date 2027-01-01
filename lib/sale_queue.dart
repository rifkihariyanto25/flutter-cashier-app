import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'product.dart';
import 'sale.dart';
import 'shop_api.dart';

/// A sale that the server does not have completely yet.
class PendingSale {
  PendingSale(
    this._sale, {
    this.sent = false,
    this.cancelled = false,
    this.rejection,
  });

  factory PendingSale.fromJson(Map<String, dynamic> json) => PendingSale(
    Sale.fromJson(json['sale'] as Map<String, dynamic>),
    sent: json['sent'] as bool,
    cancelled: json['cancelled'] as bool,
    rejection: json['rejection'] as String?,
  );

  final Sale _sale;

  /// The server has the sale. Only its cancellation may still be missing.
  bool sent;
  bool cancelled;

  /// Why the server refused this sale. It is kept, but not sent again.
  String? rejection;

  Sale get sale => cancelled ? _sale.asCancelled() : _sale;

  Map<String, dynamic> toJson() => {
    'sale': _sale,
    'sent': sent,
    'cancelled': cancelled,
    'rejection': rejection,
  };
}

/// Keeps every sale on this device until the server has confirmed it.
class SaleQueue extends ChangeNotifier {
  SaleQueue._(this.api, this._pending);

  /// Fails when the saved sales cannot be read, so they are never overwritten.
  static Future<SaleQueue> open(ShopApi api) async {
    final saved = await SharedPreferencesAsync().getString(_key);
    return SaleQueue._(api, [
      for (final item in jsonDecode(saved ?? '[]') as List)
        PendingSale.fromJson(item as Map<String, dynamic>),
    ]);
  }

  // shortcut: the whole queue is one saved value, use a database when a shop
  // stays offline for thousands of sales
  static const _key = 'pending_sales';

  final ShopApi api;
  final List<PendingSale> _pending;
  Future<void>? _sending;
  int _synced = 0;

  /// Goes up whenever the server accepted something, so its stock changed.
  int get synced => _synced;

  /// Newest first.
  List<PendingSale> get pending => List.unmodifiable(_pending.reversed);

  /// Number of sales that will still be sent by themselves.
  int get waiting => _pending.where((p) => p.rejection == null).length;

  PendingSale? find(String code) =>
      _pending.where((p) => p.sale.code == code).firstOrNull;

  /// Number of sales that the server refused and that were not cancelled.
  int get rejected =>
      _pending.where((p) => p.rejection != null && !p.cancelled).length;

  /// The stock of the server, less what it does not know was sold here.
  int? stockOf(Product product) {
    final stock = product.stock;
    if (stock == null) return null;
    return _pending
        .where((p) => !p.sent && !p.cancelled)
        .expand((p) => p.sale.items)
        .where((item) => item.productId == product.id)
        .fold<int>(stock, (left, item) => left - item.quantity);
  }

  /// Saves the sale on this device first, then tries to send it.
  Future<void> add(Sale sale) async {
    final pending = PendingSale(sale);
    _pending.add(pending);
    try {
      await _save();
    } catch (_) {
      _pending.remove(pending);
      rethrow;
    }
    notifyListeners();
    unawaited(send());
  }

  /// Cancels a sale, also when it has not reached the server.
  Future<Sale> cancel(Sale sale) async {
    final pending = find(sale.code);
    if (pending == null) {
      final cancelled = await api.cancelSale(sale.code);
      _synced++;
      notifyListeners();
      return cancelled;
    }
    pending.cancelled = true;
    try {
      await _save();
    } catch (_) {
      pending.cancelled = false;
      rethrow;
    }
    notifyListeners();
    unawaited(send());
    return pending.sale;
  }

  /// Sends everything that waits. Does nothing while it is already sending.
  Future<void> send() => _sending ??= _sendAll().whenComplete(() {
    _sending = null;
    notifyListeners();
  });

  Future<void> _sendAll() async {
    final tried = <PendingSale>{};
    while (true) {
      final next = _pending
          .where((p) => p.rejection == null && !tried.contains(p))
          .firstOrNull;
      if (next == null) return;
      tried.add(next);
      try {
        if (!next.sent) {
          await api.recordSale(next._sale);
          next.sent = true;
        }
        // Checked after every answer: it can be cancelled while it is being sent
        if (next.cancelled) await api.cancelSale(next.sale.code);
        _pending.remove(next);
        _synced++;
      } on ApiException catch (e) {
        if (e.unreachable) return;
        if (e.rejected) next.rejection = e.message;
      }
      try {
        await _save();
      } catch (_) {
        // The saved list still has this sale. Sending it again changes nothing
      }
      notifyListeners();
    }
  }

  Future<void> _save() =>
      SharedPreferencesAsync().setString(_key, jsonEncode(_pending));
}
