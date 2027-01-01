import 'package:flutter_test/flutter_test.dart';
import 'package:laci/receipt_page.dart';
import 'package:laci/report_page.dart';
import 'package:laci/sale.dart';
import 'package:laci/shop_name.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_shop.dart';

Sale sale(DateTime time, int quantity) => Sale(
  code: newSaleCode(),
  total: 12500.5 * quantity,
  paid: 50000,
  time: time,
  cancelled: false,
  items: [
    SaleItem(
      productId: 2,
      name: 'Teh Hijau',
      price: 12500.5,
      quantity: quantity,
    ),
  ],
);

void main() {
  test('writes a receipt for a chat message', () {
    expect(
      receiptText(
        sale(DateTime(2026), 2),
        time: '1 Jan 2026, 09.30',
        shopName: 'Warung Sari',
      ),
      '*Warung Sari*\n'
      '1 Jan 2026, 09.30\n'
      '\n'
      'Teh Hijau\n'
      '2 x Rp12.500,50 = Rp25.001\n'
      '\n'
      '*Total Rp25.001*\n'
      'Uang diterima Rp50.000\n'
      'Kembalian Rp24.999\n'
      '\n'
      'Terima kasih.',
    );
  });

  testWidgets('reports today and the last 7 days, and low stock', (
    tester,
  ) async {
    final shop = FakeShop();
    final queue = await shop.openQueue();
    final now = DateTime.now();
    await queue.add(sale(DateTime(now.year, now.month, now.day), 1));
    await queue.add(sale(DateTime(now.year, now.month, now.day - 6), 2));
    await queue.add(sale(DateTime(now.year, now.month, now.day - 7), 3));
    await queue.send();

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('id')],
        home: ReportPage(
          queue: queue,
          products: await queue.api.fetchProducts(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('1 transaksi, tidak'), findsOneWidget);
    expect(find.text('Teh Hijau, 1 terjual'), findsOneWidget);
    expect(find.text('Kopi Arabika, sisa 1'), findsOneWidget);

    await tester.tap(find.text('7 hari'));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 transaksi, tidak'), findsOneWidget);
    expect(find.text('Rp37.501,50'), findsOneWidget);

    await tester.tap(find.byTooltip('Nama toko di struk'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), ' Warung Sari ');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(await loadShopName(), 'Warung Sari');
  });
}
