import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:laci/cart.dart';
import 'package:laci/main.dart';
import 'package:laci/product.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_shop.dart';

void main() {
  Future<void> tapText(WidgetTester tester, String text) async {
    final finder = find.text(text).hitTestable().evaluate().isNotEmpty
        ? find.text(text).hitTestable()
        : find.text(text);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, FakeShop shop) async {
    await tester.pumpWidget(LaciApp(api: shop.api));
    await tester.pumpAndSettle();
  }

  test('changing the cart makes it a different sale', () {
    const coffee = Product(id: 1, name: 'Kopi', price: 10000, stock: 5);
    final cart = Cart()..setQuantity(coffee, 2);
    final code = cart.code;
    expect(
      code,
      matches(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      ),
    );

    cart.refresh(const [Product(id: 1, name: 'Kopi', price: 10000, stock: 1)]);
    expect(cart.code, code);
    expect(cart.lines.single.exceedsStock, isTrue);

    cart.refresh(const [Product(id: 1, name: 'Kopi', price: 12000)]);
    expect(cart.code, isNot(code));
    expect(cart.total, 24000);

    cart.refresh(const []);
    expect(cart.isEmpty, isTrue);
  });

  // A 320x568 phone with doubled text: content that overflows fails the test
  for (final scale in [1.0, 2.0]) {
    testWidgets('sells, shows the change, and cancels (text ${scale}x)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final shop = FakeShop();
      await open(tester, shop);

      await tapText(tester, 'Kopi Arabika');
      await tapText(tester, 'Kopi Arabika');
      await tester.scrollUntilVisible(
        find.text('Teh Hijau'),
        50,
        scrollable: find.byType(Scrollable).last,
      );
      await tapText(tester, 'Teh Hijau');
      await tapText(tester, 'Bayar 3 barang, Rp162.500,50');

      expect(find.textContaining('Melebihi stok tercatat (1)'), findsOneWidget);
      await tester.ensureVisible(find.byType(TextField));
      await tester.enterText(find.byType(TextField), '150000');
      await tester.pump();
      expect(find.text('Kurang Rp12.500,50'), findsOneWidget);
      final finish = find.widgetWithText(FilledButton, 'Selesaikan');
      expect(tester.widget<FilledButton>(finish).onPressed, isNull);

      await tester.enterText(find.byType(TextField), '200000');
      await tester.pump();
      await tapText(tester, 'Selesaikan');
      expect(shop.requests.single['dibayar'], 200000);
      expect(find.text('Rp37.499,50'), findsOneWidget);

      await tapText(tester, 'Transaksi baru');
      expect(find.textContaining('Bayar'), findsNothing);

      await tester.tap(find.byTooltip('Transaksi terbaru'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Rp162.500,50');
      await tapText(tester, 'Batalkan transaksi');
      await tapText(tester, 'Ya, batalkan');
      expect(find.text('Transaksi dibatalkan'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Dibatalkan'), findsOneWidget);
    });
  }

  testWidgets('a lost answer can be sent again without a second sale', (
    tester,
  ) async {
    final shop = FakeShop()..loseAnswer = true;
    await open(tester, shop);
    await tapText(tester, 'Teh Hijau');
    await tapText(tester, 'Bayar 1 barang, Rp12.500,50');
    await tapText(tester, 'Uang pas');
    await tapText(tester, 'Selesaikan');
    expect(find.textContaining('belum pasti tersimpan'), findsOneWidget);

    await tapText(tester, 'Selesaikan');
    expect(find.text('Transaksi tersimpan'), findsOneWidget);
    expect(shop.requests, hasLength(2));
    expect(shop.sales, hasLength(1));
  });

  testWidgets('a changed price is shown before the sale is finished', (
    tester,
  ) async {
    final shop = FakeShop();
    await open(tester, shop);
    await tapText(tester, 'Kopi Arabika');
    await tapText(tester, 'Bayar 1 barang, Rp75.000');
    await tester.enterText(find.byType(TextField), '100000');
    await tester.pump();
    shop
      ..products.first['harga'] = '80000.00'
      ..nextSale = () =>
          http.Response('{"message":"Produk atau harganya berubah."}', 409);
    await tapText(tester, 'Selesaikan');

    expect(find.text('Produk atau harganya berubah.'), findsOneWidget);
    expect(find.text('Total Rp80.000'), findsOneWidget);
    expect(find.text('Kembalian Rp20.000'), findsOneWidget);
    expect(shop.sales, isEmpty);
  });
}
