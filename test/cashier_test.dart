import 'package:flutter_test/flutter_test.dart';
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
    await tester.pumpWidget(LaciApp(queue: shop.openQueue()));
    await tester.pumpAndSettle();
  }

  test('the cart follows new prices and dropped products', () {
    const coffee = Product(id: 1, name: 'Kopi', price: 10000);
    final cart = Cart()..setQuantity(coffee, 2);

    cart.refresh(const [Product(id: 1, name: 'Kopi', price: 12000)]);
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
      expect(find.text('3 barang'), findsOneWidget);
      expect(find.text('Rp162.500,50'), findsOneWidget);
      await tapText(tester, 'Bayar');

      expect(find.textContaining('melebihi stok tercatat (1)'), findsOneWidget);
      for (final key in ['000', '1', '5', '0', '000']) {
        await tapText(tester, key);
      }
      expect(find.text('Rp150.000'), findsOneWidget);
      expect(find.text('Kurang'), findsOneWidget);
      expect(find.text('Rp12.500,50'), findsOneWidget);
      final finish = find.widgetWithText(FilledButton, 'Selesaikan');
      expect(tester.widget<FilledButton>(finish).onPressed, isNull);

      await tapText(tester, '165.000');
      expect(find.text('Rp2.499,50'), findsOneWidget);
      final backspace = find.byIcon(Icons.backspace_outlined);
      await tester.ensureVisible(backspace);
      await tester.tap(backspace);
      await tester.pump();
      expect(find.text('Rp16.500'), findsOneWidget);
      await tapText(tester, '200.000');
      await tapText(tester, 'Selesaikan');
      expect(shop.requests.single['dibayar'], 200000);
      expect(find.text('Rp37.499,50'), findsOneWidget);
      expect(find.bySemanticsLabel('1 lembar Rp20.000'), findsOneWidget);

      await tapText(tester, 'Transaksi baru');
      expect(find.textContaining('Bayar'), findsNothing);

      await tester.tap(find.byTooltip('Laporan dan transaksi'));
      await tester.pumpAndSettle();
      expect(find.text('Omzet'), findsOneWidget);
      final entry = find.widgetWithText(ListTile, 'Rp162.500,50');
      await tester.scrollUntilVisible(
        entry,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(entry);
      await tester.pumpAndSettle();
      await tester.tap(entry);
      await tester.pumpAndSettle();
      await tapText(tester, 'Batalkan transaksi');
      await tapText(tester, 'Ya, batalkan');
      expect(find.text('Transaksi dibatalkan'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Dibatalkan'), findsOneWidget);
    });
  }

  testWidgets('sells without internet after a restart, then sends', (
    tester,
  ) async {
    final shop = FakeShop();
    await open(tester, shop);
    await tester.pumpWidget(const SizedBox());

    shop.offline = true;
    await open(tester, shop);
    expect(find.textContaining('Belum terhubung. Produk dari'), findsOneWidget);
    expect(find.text('sisa 1'), findsOneWidget);

    await tapText(tester, 'Kopi Arabika');
    await tapText(tester, 'Bayar');
    await tapText(tester, 'Uang pas');
    await tapText(tester, 'Selesaikan');
    expect(
      find.text('Tersimpan di HP, belum terkirim ke server.'),
      findsOneWidget,
    );
    await tapText(tester, 'Transaksi baru');
    expect(find.textContaining('1 transaksi belum terkirim'), findsOneWidget);
    expect(find.text('habis'), findsOneWidget);

    await tester.tap(find.byTooltip('Laporan dan transaksi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Laporan membutuhkan koneksi'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('belum terkirim ke server'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    shop.offline = false;
    await tester.pump(const Duration(seconds: 31));
    await tester.pumpAndSettle();
    expect(shop.sales, hasLength(1));
    expect(find.textContaining('belum terkirim'), findsNothing);
    expect(find.textContaining('Belum terhubung'), findsNothing);
    expect(find.text('habis'), findsOneWidget);
  });
}
