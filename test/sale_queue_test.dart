import 'package:flutter_test/flutter_test.dart';
import 'package:laci/product.dart';
import 'package:laci/sale.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_shop.dart';

Sale sale(int quantity) => Sale(
  code: newSaleCode(),
  total: 75000 * quantity,
  paid: 75000 * quantity,
  time: DateTime(2026, 12, 30, 18, 30),
  cancelled: false,
  items: [
    SaleItem(
      productId: 1,
      name: 'Kopi Arabika',
      price: 75000,
      quantity: quantity,
    ),
  ],
);

void main() {
  const coffee = Product(id: 1, name: 'Kopi Arabika', price: 75000, stock: 10);

  test('makes version 4 UUIDs', () {
    expect(
      newSaleCode(),
      matches(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      ),
    );
  });

  test('sales survive a restart and are sent once connected', () async {
    final shop = FakeShop()..offline = true;
    final first = await shop.openQueue();
    await first.add(sale(2));
    await first.add(sale(1));
    await first.send();
    expect(first.waiting, 2);
    expect(first.stockOf(coffee), 7);

    final reopened = await shop.openQueue();
    expect(reopened.waiting, 2);
    shop.offline = false;
    await reopened.send();
    expect(reopened.pending, isEmpty);
    expect(reopened.stockOf(coffee), 10);
    expect(shop.sales, hasLength(2));
    expect(
      shop.requests.first['waktu'],
      sale(2).time.toUtc().toIso8601String(),
    );
    expect((await shop.openQueue()).pending, isEmpty);
  });

  test('a sale whose answer was lost is not recorded twice', () async {
    final shop = FakeShop()..loseAnswer = true;
    final queue = await shop.openQueue();
    await queue.add(sale(1));
    await queue.send();
    expect(queue.waiting, 1);
    await queue.send();
    expect(queue.pending, isEmpty);
    expect(shop.requests, hasLength(2));
    expect(shop.sales, hasLength(1));
  });

  test('a sale cancelled offline reaches the server as cancelled', () async {
    final shop = FakeShop()..offline = true;
    final queue = await shop.openQueue();
    final sold = sale(1);
    await queue.add(sold);
    await queue.send();
    expect((await queue.cancel(sold)).cancelled, isTrue);
    await queue.send();
    expect(queue.stockOf(coffee), 10);

    shop.offline = false;
    await queue.send();
    expect(queue.pending, isEmpty);
    expect(shop.sales.single['dibatalkan_pada'], isNotNull);
  });

  test('a sale cancelled while it is being sent is cancelled too', () async {
    final shop = FakeShop();
    final queue = await shop.openQueue();
    final sold = sale(1);
    shop.duringSale = () => queue.cancel(sold);
    await queue.add(sold);
    await queue.send();
    expect(queue.pending, isEmpty);
    expect(shop.sales.single['dibatalkan_pada'], isNotNull);
  });

  test('a refused sale is kept and does not hold up the others', () async {
    final shop = FakeShop()..refusal = 'Uang yang diterima kurang.';
    final queue = await shop.openQueue();
    await queue.add(sale(1));
    await queue.send();
    expect(queue.rejected, 1);
    expect(queue.waiting, 0);

    shop.refusal = null;
    await queue.add(sale(2));
    await queue.send();
    expect(shop.sales.single['total'], 150000);
    expect(
      (await shop.openQueue()).pending.single.rejection,
      'Uang yang diterima kurang.',
    );
  });

  test('unreadable sales are not overwritten', () async {
    final storage = SharedPreferencesAsync();
    await storage.setString('pending_sales', '[{}]');
    await expectLater(FakeShop().openQueue(), throwsA(anything));
    expect(await storage.getString('pending_sales'), '[{}]');
  });
}
